# Afterglow / ACID

**An ASCII theme for Windows 11.** Open Start to find Saturn, a solar flare or a twisting helix. The colors follow you into the taskbar, Search, Explorer and Alt+Tab.

[Download the main release](https://github.com/debelyy/afterglow-ascii/releases/latest) · [Quick Setup ZIP (preview)](https://github.com/debelyy/afterglow-ascii/releases/download/v0.2.0-quick.1/Afterglow-Quick-0.2.0.zip) · [На русском](README.ru.md) · [Installation](#install) · [Controls](#controls) · [Restore](#restore)

![Six four-second Start animations, stacked for comparison](docs/afterglow.gif)

*Six palettes shown together. Windows displays one strip at a time.*

| Orbit | Flare | Helix |
|:---:|:---:|:---:|
| ![Lime Saturn](Acid/Thumb/01.png) | ![Orange accretion disk](Acid/Thumb/02.png) | ![Mint double helix](Acid/Thumb/03.png) |
| **Vortex** | **Quasar** | **Phase** |
| ![Violet knot](Acid/Thumb/04.png) | ![Pink horizon](Acid/Thumb/05.png) | ![Electric blue signal](Acid/Thumb/06.png) |

## Try it first

Extract the ZIP and open **Gallery.html** locally. Use the arrow keys, shuffle or filter by palette. Click the flyout title to switch between the comet, the volume wave and the language pattern. Nothing gets installed. For wallpapers alone, select the **Walls** folder in Windows Settings → Personalization → Background → Slideshow.

## What changes

- 30 original 1920 × 1080 wallpapers, 30 Start animations and six extra colorways of Saturn. Start uses local 720 × 84 GIFs at 8 fps.
- A dark system theme with a fixed violet accent. The six rotating palettes style Start, Search, the taskbar, the clock and supported Explorer surfaces. Your application icons, fonts and cursors stay in place.
- Two short passes of ASCII motion on Alt+Tab, the volume and brightness overlay, and the language switcher. Replay depends on when Windows creates the panel.
- Optional [CPU and RAM tray indicators](#optional-tray-monitor), distributed as C++ source.

Windows shuffles the still wallpapers. A scheduled PowerShell job checks the primary display every 30 minutes, starting about 31 minutes after installation. It takes the palette from the wallpaper index and picks another palette if that would immediately repeat. Each palette has its own shuffled deck of five Start scenes. No repeats within a deck, including across its reset. The wallpaper and Start artwork can differ. Opening Start again shows the current loop.

## Install

### Quick setup · 0.2 preview

For Windows 11 x64 without Windhawk. Save your current Windows theme under a distinct name first. Extract the ZIP, double-click **Setup.cmd** as a normal user, review the changes and select **Yes**. If Windows blocks scripts, review the files and your device policy before proceeding.

After confirmation, Setup copies files to `%LOCALAPPDATA%\Programs\Afterglow-ACID`, tests 96 profiles, downloads [Windhawk 2.0 beta 1](https://github.com/ramensoftware/windhawk/releases/tag/2.0.0-beta.1) and checks its SHA-256 and Authenticode signature. It sets up a dedicated portable copy and three mods for Start, the taskbar and Explorer. Windhawk starts at sign-in. A scheduled task rotates scenes every 30 minutes. Internet access is required.

Use **Control.cmd** or **Restore.cmd** in the permanent folder. Cancel leaves it untouched. If the download fails, retry **Setup.cmd** from the permanent folder. Existing Windhawk users should follow the manual instructions below. The automated test installs Windhawk and three disabled mods on Windows Server. Interactive Windows 11 theme activation and restoration still need testing. This public edition excludes the author's personal shortcuts, settings and extra utilities.

### Manual setup

**Preview release.** Built around Windows 11 x64, Windows PowerShell 5.1 and [Windhawk 2.0 beta 1](https://github.com/ramensoftware/windhawk/releases/tag/2.0.0-beta.1). Windhawk runs in the background and loads native mods into the Windows shell. Windows updates can change which controls are available. Review the [installer](scripts/Install.ps1) and [controller](Afterglow.ps1) before running them.

1. Save your current theme under a unique name in Settings → Personalization → Themes. Restore uses this name. Keep the saved theme installed.
2. Extract Afterglow to a permanent, writable local folder. Keep the folder private to your Windows account. Avoid network drives. Leave it in place while the theme is active.
3. Download Windhawk from the release above. Choose **Portable** and put its files inside the **Windhawk** subfolder next to Install.cmd. You should have `Windhawk\windhawk.exe`, `Windhawk\windhawk-cli.exe` and `Windhawk\windhawk.ini`. Close Windhawk before installing. Use a fresh portable copy. If you already run another Windhawk setup, use the manual option below to avoid competing startup entries.
4. Run **Test.cmd**. It builds 96 local profiles and checks the images, XAML and shuffle logic. It does not activate the theme.
5. Run **Install.cmd** as your regular user. Type **INSTALL** after reading the prompt. Internet access is needed to download the three Windhawk mods. The first scene is lime Saturn.
6. Open Start, press Alt+Tab and try **Control.cmd** → **8** to check status. Check **2** to shuffle immediately.

The installer uses the official CLI for [Start Menu Styler 1.8](https://windhawk.net/mods/windows-11-start-menu-styler), [Taskbar Styler 1.11.2](https://windhawk.net/mods/windows-11-taskbar-styler) and [File Explorer Styler 1.7.2](https://windhawk.net/mods/windows-11-file-explorer-styler). It adds one per-user theme file, one Startup shortcut and one limited, interactive scheduled task. No password is stored. The ZIP contains no compiled programs.

### Manual option for an existing setup

Run **Prepare.cmd** to generate local files only. Save your existing Windhawk settings first. Choose one subfolder of `Generated`, for example `Orbit`. In the Advanced settings of the corresponding mods, import the contents of `OrbitLive.json`, `BarLive.json` and `Explorer.json`. Use the platform's slideshow settings for the wallpapers. This route has no automatic rotation of Windhawk settings and no managed rollback. Restore your own exported settings to undo it.

## Controls

Open **Control.cmd**. For scripts, run `powershell.exe -NoProfile -File .\Afterglow.ps1 Shuffle` and substitute the command below.

| Key | Command | Result |
|---|---|---|
| 1 | Next | Ask Windows for the next wallpaper and change the shell palette |
| 2 | Shuffle | Change the shell and Start without touching the wallpaper |
| 3 | Saturn | Toggle Saturn-only Start artwork while colors keep changing |
| 4 | Switch | Toggle still frames for Start and popup artwork |
| 5 | Popups | Toggle flyout artwork independently of Start |
| 6 | Pin | Pause automatic changes to the shell and Start. The Windows slideshow continues |
| 7 | Resume | Unpin and choose a scene |
| 8 | Check | Show the wallpaper, profile, task status and enabled mods |
| 9 | | Close the controller |

**Battery and memory.** Static artwork is chosen on battery at the next update. There is no resident Afterglow video player. Windhawk, the Windows shell, GIF decoding and the optional tray monitor still use resources. For lower overhead use **4** or **5**. The first run after sleep may be delayed. Windows can also pause slideshow rotation on battery.

## Restore

Run **Restore.cmd** before moving or deleting the folder. It unregisters the managed task, removes its own Windhawk shortcut, exits the dedicated portable instance, disables the three mods, switches back to the saved theme if Afterglow is active and removes its unchanged theme file. The portable files and generated profiles remain on disk.

If the saved theme was renamed or removed, select a different theme in Settings and retry. If Windhawk fails, exit it from the tray first. For manual recovery see [troubleshooting](docs/NOTES.md).

## Optional tray monitor

With Visual Studio C++ Build Tools and a Windows SDK, open an **x64 Native Tools Command Prompt** in the project folder. Run `tray\build.cmd` and then `tray\CpuRam.exe`. No startup entry is created. Click either number for Task Manager. Right-click for colors or to close both. The menu and tooltips are in Russian. Close it separately before deleting the folder.

## Credits and license

Artwork generators and implementation by [debelyy](https://github.com/debelyy). [MIT](LICENSE) covers the project code and original artwork. Windhawk, the mods and developer tools are distributed separately under their own licenses. See [build notes, compatibility and references](docs/NOTES.md).
