# Installs or updates Timo Assistant on Windows. No sign-in needed.
& {
  $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
  $from = if ($env:TIMO_FROM) { $env:TIMO_FROM } else { 'https://raw.githubusercontent.com/timacade18-web/timo-downloads/files' }
  try {
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'Timo needs 64-bit Windows.' }
    $dir = Join-Path $env:TEMP 'timo-install'
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
    New-Item $dir -ItemType Directory | Out-Null
    $list = Join-Path $dir 'LATEST'
    Invoke-WebRequest "$from/LATEST" -OutFile $list -UseBasicParsing
    $line = Get-Content $list | Where-Object { $_ -match '^[0-9a-f]{64} \d+ Timo-Assistant-Setup-[\d.]+\.exe$' } | Select-Object -First 1
    if (-not $line) { throw 'There is no Timo for Windows in the newest version.' }
    $want, $parts, $name = $line -split ' '
    $exe = Join-Path $dir $name
    $out = [IO.File]::Create($exe)
    try {
      for ($i = 0; $i -lt [int]$parts; $i++) {
        Write-Host "Downloading $name, part $($i + 1) of $parts. This can take a few minutes..."
        $piece = "$exe.$i"
        Invoke-WebRequest "$from/$name.$i" -OutFile $piece -UseBasicParsing
        $in = [IO.File]::OpenRead($piece); try { $in.CopyTo($out) } finally { $in.Close() }
        Remove-Item $piece
      }
    } finally { $out.Close() }
    if ((Get-FileHash $exe -Algorithm SHA256).Hash -ne $want) { throw 'The download is damaged. Try again.' }
    Write-Host "Installing $name..."
    $run = Start-Process $exe -ArgumentList '/S' -Wait -PassThru
    if ($run.ExitCode -ne 0) { throw "The installer stopped (code $($run.ExitCode))." }
    $now = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\TimoAssistant').DisplayVersion
    $more = if (Test-Path (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\timo.cmd')) { ' Next time, just type: timo update' } else { '' }
    Write-Host "Done. Timo $now is installed.$more" -ForegroundColor Green
    Start-Process (Join-Path $env:LOCALAPPDATA 'Programs\Timo Assistant\Timo Assistant.exe')
  } catch { Write-Host "$($_.Exception.Message)" -ForegroundColor Red; Write-Host 'Nothing was changed.' -ForegroundColor Red }
}
