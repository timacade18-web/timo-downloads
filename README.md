# Timo Assistant: downloads

An assistant for Windows, Mac and Linux that you talk or type to. It sees your screen, then does things for you, shows you how, or answers your question, using the AI you choose. It can also work on several jobs at once while you keep talking.

No sign-in is needed. The same command installs Timo the first time and updates it later. Your key and settings are kept.

## Windows 10 and 11 (64-bit)

Open **PowerShell**, paste this line and press Enter:

```powershell
irm https://raw.githubusercontent.com/timacade18-web/timo-downloads/files/install.ps1 | iex
```

You do not need to be an administrator.

## Mac (macOS 14 or later)

Open **Terminal**, paste this line and press Enter:

```sh
curl -fsSL https://raw.githubusercontent.com/timacade18-web/timo-downloads/files/install.sh | sh
```

When you first ask Timo to do something, the Mac asks for two permissions. In **System Settings > Privacy & Security**, turn on Timo Assistant under **Accessibility** and **Screen & System Audio Recording**, then quit Timo and open it again. The Mac may ask again after an update.

## Linux (64-bit Intel or AMD)

```sh
curl -fsSL https://raw.githubusercontent.com/timacade18-web/timo-downloads/files/install.sh | sh
```

It asks for your computer password, because it installs an app. **Do it** and **Show me** need an X11 (Xorg) session.

## Updates

Timo looks for a new version when it opens and once a day. Press **Update now** when it tells you, or go to **Settings > About**.

From version 1.0.1 you can also type `timo update` in PowerShell or Terminal. `timo open`, `timo version` and `timo remove` work too.

Every download is checked before it is installed. The files are on the [files](https://github.com/timacade18-web/timo-downloads/tree/files) branch, cut into pieces that the installer joins.
