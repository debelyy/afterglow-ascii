# Afterglow ACID · technical notes

[English](../README.md) · [Русский](../README.ru.md)

## Compatibility

The artwork and shell effects were exercised on Windows 11 x64 at 1920 × 1080 and 125% scaling. The public installer and removal script have **not** been tested end to end on a second clean PC. Treat this as a preview. Save your existing Windows theme under a unique name first. The installer records that name and cannot reconstruct unsaved changes.

The three mods use Windows control names. Windows updates, DPI, language, layout and accessibility settings can change their appearance. The controller reads the desktop cache and falls back to the first display reported by Windows. It chooses one set of colors for the entire shell, including multi-monitor setups. A manual wallpaper change can put the two timers out of sync. Use **Next** to bring them together.

The portable workflow checks the signatures of the Windhawk binaries and expects the versions linked in the README. Use an account-private local folder with a simple path. Scripts are unsigned. If your device blocks scripts, native mods or the download, leave its protections enabled. You can still browse the HTML gallery or use the Wallpapers option in Windows with the `Walls` folder.

## Local files and diagnostics

- **Test.cmd** regenerates profiles in `Generated` and checks paths, XML, static styles and shuffled selections. It doesn't call the Windhawk CLI or apply a theme.
- **Prepare.cmd** only generates files. To customize a profile, edit a copy of the JSON template in `profiles`. The string `__ART__` becomes a local file URI. A later Prepare or Test replaces generated profiles.
- **Control → 8** shows Windows slideshow status, selection, task result and installed mods. **Control → 7** resumes a pinned palette. **3** toggles Saturn-only mode. Check battery power and static mode if nothing moves.
- Keep `Generated/installation.json` until Restore succeeds. Generated profiles contain absolute local paths. Keep these files, your portable install and any personal exports out of pull requests.
- Windows schedules a short-lived PowerShell process. Windhawk and the optional tray monitor stay resident. Shell hosts still decode images. Compare the same set of open windows on your own machine, then try **4** for static artwork or **5** to remove popup art.

## Manual recovery

First try **Restore.cmd** from the original directory. For a manually imported profile, restore your own Windhawk exports instead. If the automated restore cannot finish, check the following for the dedicated portable setup only.

1. In Task Scheduler, inspect **Afterglow ACID Shuffle**. Remove it only if its action runs this folder's Afterglow.ps1 with the Tick argument.
2. Open `shell:startup` and check **Afterglow ACID Windhawk.lnk**. Remove only the shortcut pointing to this project's portable copy.
3. Disable the three stylers in that copy, exit Windhawk from the tray and close the optional monitor separately. Sign out and back in if the shell still shows a stale style.
4. Choose the saved theme in Personalization. Remove `%LOCALAPPDATA%\Microsoft\Windows\Themes\Afterglow-ACID.theme` only if it still matches the ThemeHash in the installation record. Keep any modified files.

## Regenerating artwork

The ZIP already contains the rendered artwork. To experiment, use Node.js and FFmpeg on PATH, then run these commands from the repository root in order.

```sh
node tools/render.mjs gif
node tools/rings.mjs
node tools/accents.mjs
```

Look in `tools/Art` and `tools/Walls` for the outputs. The renderers write to their own working folders and replace previous renders there. Review changes before copying selected results into `Acid/Art` and `Walls`. Gallery thumbnails and the README preview are separate presentation assets. For the optional native indicators use `tray\build.cmd` from an x64 MSVC developer prompt with the Windows SDK installed.

## References

The [Microsoft theme file format](https://learn.microsoft.com/en-us/windows/win32/controls/themesfileformat-overview) describes the desktop settings. Automatic theme selection uses an undocumented Windows COM interface. See the [IThemeManager2 interface reference](https://github.com/namazso/ThemeToolSharp/blob/master/ThemeToolSharp/IThemeManager2.cs). Its layout and flags for preserving personal settings may change with Windows updates.

For control names and style syntax see the Windhawk guides for [Start](https://github.com/ramensoftware/windows-11-start-menu-styling-guide), [the taskbar](https://github.com/ramensoftware/windows-11-taskbar-styling-guide) and [File Explorer](https://github.com/ramensoftware/windows-11-file-explorer-styling-guide).
