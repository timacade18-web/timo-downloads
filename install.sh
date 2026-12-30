#!/bin/sh
# Installs or updates Timo Assistant on a Mac or on Linux.
set -eu
FROM=${TIMO_FROM:-https://raw.githubusercontent.com/timacade18-web/timo-downloads/files}
say() { printf '%s\n' "$*"; }
stop() { say "$*" >&2; exit 1; }
[ "$(id -u)" != 0 ] || [ "${TIMO_AS_ROOT:-}" ] || stop 'Run this as yourself, not with sudo.'
OS=$(uname -s); ARCH=$(uname -m)
command -v curl >/dev/null 2>&1 || stop 'Timo needs "curl" to download. Install it, then run this again.'
case "$OS" in
  Darwin) [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || stop 'Timo needs macOS 14 or later.'
    case "$ARCH" in arm64) F='-mac-arm64\.zip' ;; *) F='-mac-x64\.zip' ;; esac ;;
  Linux) [ "$ARCH" = x86_64 ] || stop 'Timo for Linux needs a 64-bit Intel or AMD computer.'
    if command -v apt-get >/dev/null 2>&1; then F='-linux-amd64\.deb'; elif command -v dnf >/dev/null 2>&1; then F='-linux-x86_64\.rpm'; else F='-linux-x64\.tar\.gz'; fi ;;
  *) stop 'This installer is for Mac and Linux. On Windows, use install.ps1.' ;;
esac
DIR=$(mktemp -d); trap 'rm -rf "$DIR"' EXIT; trap 'exit 1' INT TERM
say 'Downloading the newest Timo...'
curl -fsSL --retry 3 -o "$DIR/LATEST" "$FROM/LATEST" || stop 'Download failed. Check your internet connection and try again.'
LINE=$(grep -E "^[0-9a-f]{64} [0-9]+ Timo-Assistant-[0-9.]+$F\$" "$DIR/LATEST" | head -n 1); [ -n "$LINE" ] || stop 'There is no Timo for this computer in the newest version.'
WANT=${LINE%% *}; REST=${LINE#* }; PARTS=${REST%% *}; FILE=${REST#* }; cd "$DIR"; i=0; : > "$FILE"
while [ "$i" -lt "$PARTS" ]; do
  say "Part $((i + 1)) of $PARTS"; curl -fL --retry 3 --progress-bar -o piece "$FROM/$FILE.$i" || stop 'Download failed. Check your internet connection and try again.'
  cat piece >> "$FILE"; rm piece; i=$((i + 1))
done
if command -v sha256sum >/dev/null 2>&1; then GOT=$(sha256sum "$FILE" | cut -d' ' -f1); else GOT=$(shasum -a 256 "$FILE" | cut -d' ' -f1); fi
[ "$WANT" = "$GOT" ] || stop 'The download is damaged. Nothing was installed. Try again.'
say "Installing $FILE..."
# The "timo" command: timo update, timo open, timo version, timo remove
command_file() {
  cat <<'CMD'
#!/bin/sh
MAC="$HOME/Applications/Timo Assistant.app"; LIN='/opt/Timo Assistant/timo-assistant'
DO=${1:-open}; [ "$DO" != app ] || DO=${2:-open}
case "$DO" in
  update|install) curl -fsSL https://raw.githubusercontent.com/timacade18-web/timo-downloads/files/install.sh | sh ;;
  open) if [ "$(uname -s)" = Darwin ]; then open "$MAC"; else (setsid "$LIN" >/dev/null 2>&1 &); fi ;;
  version) if [ "$(uname -s)" = Darwin ]; then defaults read "$MAC/Contents/Info" CFBundleShortVersionString; elif command -v dpkg-query >/dev/null 2>&1; then dpkg-query -W -f '${Version}\n' timo-assistant; elif command -v rpm >/dev/null 2>&1; then rpm -q --qf '%{VERSION}\n' timo-assistant; else echo 'See the top of the Timo window.'; fi ;;
  remove|uninstall)
    if [ "$(uname -s)" = Darwin ]; then pkill -f 'Timo Assistant.app/Contents/MacOS/Timo Assistant'; rm -rf "$MAC"; rm -f "$HOME/.local/bin/timo"
    elif command -v apt-get >/dev/null 2>&1; then sudo apt-get remove -y timo-assistant && sudo rm -f /usr/local/bin/timo
    elif command -v dnf >/dev/null 2>&1; then sudo dnf remove -y timo-assistant && sudo rm -f /usr/local/bin/timo
    else sudo rm -rf '/opt/Timo Assistant' /usr/local/bin/timo /usr/local/bin/timo-assistant; fi; echo 'Timo is removed.' ;;
  *) printf '%s\n' 'timo open      Open Timo' 'timo update    Get the newest version' 'timo version   Show your version' 'timo remove    Uninstall Timo' ;;
esac
CMD
}
command_file > timo-command; chmod 755 timo-command
if [ "$OS" = Darwin ]; then
  APP="$HOME/Applications/Timo Assistant.app"; mkdir -p "$HOME/Applications"; ditto -x -k "$FILE" new; codesign --verify --deep "new/Timo Assistant.app" || stop 'The app is damaged. Nothing was installed.'
  pkill -f "Timo Assistant.app/Contents/MacOS/Timo Assistant" || true; sleep 1
  rm -rf "$APP.old"; [ ! -e "$APP" ] || mv "$APP" "$APP.old"
  if mv "new/Timo Assistant.app" "$APP"; then rm -rf "$APP.old"; else [ ! -e "$APP.old" ] || mv "$APP.old" "$APP"; stop 'The new version could not be put in place. Your old one is still there.'; fi
  mkdir -p "$HOME/.local/bin"; cp timo-command "$HOME/.local/bin/timo"; NEW=
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) NEW=1; grep -qs '\.local/bin' "$HOME/.zprofile" || printf '\n# Added by Timo, for the "timo" command\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$HOME/.zprofile" ;; esac
  say "Done. Timo $(defaults read "$APP/Contents/Info" CFBundleShortVersionString) is installed. Next time, just type: timo update"; [ -z "$NEW" ] || say 'Open a new Terminal window first, so it knows the "timo" command.'; [ "${TIMO_NO_OPEN:-}" ] || open "$APP"
else
  SUDO=sudo; [ "$(id -u)" != 0 ] || SUDO=
  case "$FILE" in
    *.deb) chmod 755 "$DIR"; $SUDO apt-get update -q || true; $SUDO apt-get install -y "$DIR/$FILE" ;; # a fresh list first, or the parts Timo needs may not be found
    *.rpm) $SUDO dnf install -y "$DIR/$FILE" ;;
    *) mkdir -p new; tar xzf "$FILE" -C new --strip-components 1; $SUDO rm -rf '/opt/Timo Assistant'; $SUDO mv new '/opt/Timo Assistant'; $SUDO chown -R root:root '/opt/Timo Assistant'; $SUDO chmod 4755 '/opt/Timo Assistant/chrome-sandbox'; $SUDO ln -sf '/opt/Timo Assistant/timo-assistant' /usr/local/bin/timo-assistant ;;
  esac
  pkill -f '^/opt/Timo Assistant/timo-assistant' || true
  $SUDO mkdir -p /usr/local/bin; $SUDO cp timo-command /usr/local/bin/timo; $SUDO chmod 755 /usr/local/bin/timo
  say 'Done. Timo is installed. To open it, type: timo open. To update it, type: timo update'
  if [ -z "${TIMO_NO_OPEN:-}" ] && [ "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then sleep 1; (setsid '/opt/Timo Assistant/timo-assistant' >/dev/null 2>&1 &); fi
fi
