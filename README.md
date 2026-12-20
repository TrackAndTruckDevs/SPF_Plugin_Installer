<h1 align="center">SPF Plugin Installer</h1>

<p align="center">
    <a href="https://github.com/TrackAndTruckDevs/SPF_Plugin_Installer/releases/latest/" target="_blank" title="SPF Ghidra Pattern Helper release">
        <img alt="GitHub Release" src="https://img.shields.io/github/v/release/TrackAndTruckDevs/SPF_Plugin_Installer">
    </a>
    <a href="/LICENSE" title="SPF_Plugin_Installer license">
        <img alt="GitHub License" src="https://img.shields.io/github/license/TrackAndTruckDevs/SPF_Plugin_Installer">
    </a>
</p>


<p align="center">
    <a href="https://www.patreon.com/TrackAndTruckDevs" target="_blank" title="Support us on Patreon">
        <img alt="Patreon" src="https://img.shields.io/badge/patreon-become%20a%20patron-340402?style=flat&logo=patreon">
    </a>
    <a href="https://github.com/TrackAndTruckDevs/SPF_Plugin_Installer/stargazers" title="Liked it? Starred">
        <img src="https://img.shields.io/github/stars/TrackAndTruckDevs/SPF_Plugin_Installer?style=flat&logo=github" alt="Stars" />
    </a>
    <a href="https://discord.gg/kadd8AQuMt" target="_blank" title="Join our Discord">
        <img alt="Discord" src="https://img.shields.io/badge/discord-join-7289da?style=flat&logo=discord&logoColor=white">
    </a>
    <a href="https://youtube.com/@TrackAndTruck" target="_blank" title="Subscribe to our channel">
        <img alt="Youtube" src="https://img.shields.io/badge/youtube-subscribe-orange?logo=youtube&style=flat">
    </a>
</p>

# SPF Plugin Installer Template

A ready-to-use **NSIS** install script for plugins of the
[SPF Framework](https://github.com/TrackAndTruckDevs/SPF-Framework)
(a mod framework for *American Truck Simulator* and *Euro Truck Simulator 2*).

You fill in a handful of values at the top of the script, drop your plugin into a
`dist\` folder, compile once — and get a professional, multilingual Windows
installer (`.exe`) that:

- detects your games and verifies that SPF Framework is actually installed there,
- copies your plugin into the correct `spfPlugins\<YourPlugin>\` folder,
- registers a proper entry in **Apps & Features** with an icon,
- and later uninstalls *only* your plugin — never the framework, never your
  settings, never other plugins.

The template is written to be shared: every comment is in English and everything
a developer must change lives in one clearly marked block at the top of the file.

---

## Why NSIS instead of Inno Setup?

The obvious first choice for a Windows installer is
[Inno Setup](https://jrsoftware.org/isinfo.php) — and it is a fine tool. But
installers built with Inno Setup have a long-standing reputation on
[VirusTotal](https://www.virustotal.com/): automated scanners produce a
**large number of false-positive detections** for Inno-based executables, even
when the script is completely benign and the source is open. End users who check
a download before running it are then scared off by a red banner that means
nothing.

This template therefore uses **NSIS** ([nsis.sourceforge.io](https://nsis.sourceforge.io/),
sources on [GitHub — NSIS-Dev](https://github.com/NSIS-Dev)). NSIS-built
executables are generally flagged far less often, while still giving us
everything we need: Modern UI, 20 languages, custom pages, registry handling
and a small footprint.

> [!TIP]
> **Offer both a setup `.exe` and a portable version.** Even with clean
> antivirus results, some users simply do not trust installers — and they are
> right to be careful. Alongside the setup program, publish a plain ZIP of the
> plugin folder (the same content you put into `dist\`). A portable user just
> extracts it into `bin\win_x64\plugins\spfPlugins\<YourPlugin>\` manually.
> Two download options cost you nothing and remove the last reason for a
> negative issue.

---

## Features

- **Automatic game detection** — registry first, then a real Steam library
  scan (all libraries, not just `C:\`).
- **Framework verification** — a game only appears in the installer if
  `spf-framework.dll` really exists in its plugin folder.
- **Portable framework support** — a manually copied framework is detected and
  registered automatically.
- **Minimum framework version check** — reads the version resource of the
  installed `spf-framework.dll` and warns (or blocks) if it is too old.
- **Reinstall / downgrade logic** — installing the same version is a silent
  reinstall; installing an *older* version over a newer one asks first.
- **Per-user installation** — no administrator rights required
  (`RequestExecutionLevel user`).
- **20 languages** with a language-selection dialog, remembered per user.
- **Custom path confirmation page** — the user sees and can correct the game
  folders before anything is copied; every path is validated against the
  framework DLL.
- **Safe uninstall** — removes only the plugin's own folder, shortcuts and
  registry keys. `HKCU\Software\SPF_Framework` itself is never touched.
- **Solid LZMA compression**, full Unicode, version resource in the setup EXE.

---

## Repository layout

```text
SPF_Installer/
├── plugin-installer.nsi     <- the template (the only file you edit)
├── dist/
├── icon.ico                 <- installer + uninstaller + Apps & Features icon
├── 150×57.bmp               <- header bitmap (optional)
├── 164×164.bmp              <- welcome/finish bitmap (optional)
└── Output/                  <- created by the compiler, holds the setup EXE
```

`dist\` contains **exactly one folder**, and its name must match `PLUGIN_NAME`.
Everything inside that folder is copied verbatim — the framework treats each
folder inside `spfPlugins\` as one plugin, so the internal structure is up to
you.

---

## Quick start

1. **Copy** `plugin-installer.nsi` next to your `dist` folder.
2. **Place your plugin** into `dist\` as a single folder named after it:

   ```text
   dist\MyPlugin\MyPlugin.dll
   dist\MyPlugin\data\...
   ```

3. **Edit only the developer block** at the top of the script:

   ```nsis
   !define PLUGIN_NAME        "MyPlugin"
   !define PLUGIN_VERSION     "1.2.0"
   !define PLUGIN_PUBLISHER   "YourNameOrTeam"
   !define PLUGIN_URL         "https://github.com/you/myplugin"
   !define PLUGIN_MIN_FW      "1.1.0"
   !define PLUGIN_DESCRIPTION "Short description shown on the welcome page."
   ```

4. **(Optional)** Replace `icon.ico` and the two bitmap files with your own
   artwork, and translate `IDS_PLUGIN_DESC` / welcome strings if you want the
   description localized (a fallback English string is already there).
5. **Compile:**

   ```bash
   makensis plugin-installer.nsi
   ```

   The installer appears as `Output\MyPlugin-setup.exe`.

> [!NOTE]
> Keep the script saved as **UTF-8 with BOM**. NSIS detects the character set
> from the BOM; without it, non-ASCII characters (file names with `×`, localized
> strings) are read as ANSI and the compile fails with misleading
> "no files found" errors.

---

## Developer configuration reference

| Define | Required | Meaning |
| --- | --- | --- |
| `PLUGIN_NAME` | yes | Plugin folder name inside `dist\`, registry sub-key name, uninstall entry name. **Must match the `dist` folder exactly.** |
| `PLUGIN_VERSION` | yes | Version string, e.g. `"1.2.0"`. Used for the downgrade check, `DisplayVersion` and the EXE version resource. |
| `PLUGIN_PUBLISHER` | yes | Your name / team, shown in Apps & Features and the version resource. |
| `PLUGIN_URL` | yes | Project home page (Apps & Features "Support link"). |
| `PLUGIN_MIN_FW` | yes | Minimum required SPF Framework version, e.g. `"1.1.0"`. Set `"0.0.0"` to skip the check. |
| `PLUGIN_DESCRIPTION` | yes | 1–2 sentence description appended to the welcome page. |
| `MUI_ICON` / `MUI_UNICON` | optional | Installer/uninstaller icon. Point to your own `.ico` or remove the defines. |
| `MUI_HEADERIMAGE_BITMAP` etc. | optional | Header and welcome/finish bitmaps. Remove the defines to use stock NSIS artwork. |

Everything below the `END OF DEVELOPER CONFIGURATION` line is generic and
should not need changes.

---

## What the installer does, step by step

### 1. Language selection

A Modern UI language dialog with **20 languages** is shown on every launch.
The choice is stored per user in
`HKCU\Software\SPF_Framework\Language` and reused next time.

Supported: English, Ukrainian, German, French, Spanish, Polish, Russian,
Portuguese (Brazil & Portugal), Italian, Dutch, Turkish, Czech, Hungarian,
Simplified Chinese, Japanese, Korean, Norwegian, Danish, Finnish.

### 2. Welcome page

Shows the localized description of the plugin plus your
`PLUGIN_DESCRIPTION`.

### 3. Framework detection

Detection runs before any page that depends on it, in this order:

1. **Registry** — reads `HKCU\Software\SPF_Framework\DllPathATS` and
   `DllPathETS2`. If the recorded DLL exists, the game root is derived from it.
2. **Steam scan** — locates the Steam root
   (`HKCU\Software\Valve\Steam`, `HKLM\...\Valve\Steam`, then common default
   paths), opens `steamapps\libraryfolders.vdf` (every library, including
   external drives) and looks for the game manifests:

   | Game | Steam AppID | Manifest |
   | --- | --- | --- |
   | American Truck Simulator | `270880` | `appmanifest_270880.acf` |
   | Euro Truck Simulator 2 | `227300` | `appmanifest_227300.acf` |

   The `installdir` value from the manifest gives the exact game root —
   no guessing from folder names.
3. **Verification** — for every candidate the installer requires the file

   ```text
   <GameRoot>\bin\win_x64\plugins\spf-framework.dll
   ```

   to exist. A game without the framework is treated as "not installed".
4. **Portable registration** — if the framework DLL is found on disk but no
   registry value exists (framework was copied manually), the installer writes
   `DllPathATS` / `DllPathETS2` for you, so the next run (and the framework
   itself) finds it.

If **neither game** has the framework, a dedicated page explains that SPF
Framework must be installed first, offers a button that opens the
[releases page](https://github.com/TrackAndTruckDevs/SPF-Framework/releases),
and closes the installer — nothing is installed without the framework.

### 4. Minimum framework version (optional)

When `PLUGIN_MIN_FW` is not `0.0.0`, the installer reads the `FILEVERSION`
resource of each found `spf-framework.dll` and compares it with your required
version. If the installed framework is older, you get a warning with the option
to install anyway. Because it reads the DLL itself, the check also works for
portable framework installs that never touched the registry.

### 5. Components page

| Section | Default | Notes |
| --- | --- | --- |
| `<PluginName> (required)` | checked, read-only | Uninstaller, registry entries, icon. |
| Games → ATS / ETS2 | checked | One subsection per game where the framework was found. Games without the framework are shown **read-only and unselected**. |
| Create desktop shortcut… | **unchecked** | Opt-in: creates a shortcut to the installed plugin folder for each selected game. |

### 6. Path confirmation page

Shows the detected game roots in editable fields with a **Browse…** button.
When the user presses Next, every path is re-validated: the folder must contain
`bin\win_x64\plugins\spf-framework.dll`. Invalid paths cannot be confirmed.

### 7. Installation

For each selected game the contents of `dist\<PLUGIN_NAME>\*` are copied to:

```text
<GameRoot>\bin\win_x64\plugins\spfPlugins\<PLUGIN_NAME>\
```

Then the registry entries and the Apps & Features record are written (see
below), and the uninstaller is placed in
`%LOCALAPPDATA%\Programs\<PLUGIN_NAME>\`.

---

## What is written to the registry

All keys are **per user** (`HKCU`) — no admin rights, no machine-wide changes.

### Plugin data

```text
HKCU\Software\SPF_Framework\Plugins\<PLUGIN_NAME>
```

| Value | Example | Meaning |
| --- | --- | --- |
| `Name` | `MyPlugin` | Plugin name. |
| `Version` | `1.2.0` | Installed version (drives the downgrade check). |
| `Publisher` | `YourNameOrTeam` | Publisher. |
| `PluginDirATS` | `D:\Steam\steamapps\common\American Truck Simulator\bin\win_x64\plugins\spfPlugins\MyPlugin` | Full path of the installed folder in ATS (absent if ATS was not selected). |
| `PluginDirETS2` | `…\Euro Truck Simulator 2\bin\win_x64\plugins\spfPlugins\MyPlugin` | Same for ETS2. |
| `InstallDate` | `2026-12-20` | Installation date (`YYYY-MM-DD`). |

### Uninstall entry (Apps & Features)

```text
HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\<PLUGIN_NAME>
```

| Value | Meaning |
| --- | --- |
| `DisplayName` | Shown in Apps & Features. |
| `DisplayVersion` | Plugin version. |
| `Publisher` | Publisher. |
| `URLInfoAbout` | Project URL. |
| `InstallLocation` | `%LOCALAPPDATA%\Programs\<PLUGIN_NAME>` (uninstaller + icon). |
| `UninstallString` | Runs `uninstall.exe`. |
| `DisplayIcon` | `…\icon.ico` — gives the entry its icon. |
| `NoModify` / `NoRepair` | Hide the Modify/Repair buttons. |
| `EstimatedSize` | Size in KB, computed from the installed files. |

### Framework keys (read-only for this installer)

`HKCU\Software\SPF_Framework\DllPathATS` / `DllPathETS2` are **read** during
detection and only **written** when a portable framework was found without a
registry entry. The language choice is stored in
`HKCU\Software\SPF_Framework\Language`.

---

## Uninstall behavior

The uninstaller (Apps & Features → Uninstall, or `uninstall.exe`) shows a
confirmation page listing exactly the folders it will remove, then:

1. **Deletes the plugin folders** recorded in `PluginDirATS` / `PluginDirETS2`.
   As an extra safety guard, a path is only removed if it actually ends with
   `\spfPlugins\<PLUGIN_NAME>` — a corrupted registry value can never make it
   delete the wrong directory.
2. **Deletes the desktop shortcuts** created by the shortcut section.
3. **Deletes its own registry keys**: `Software\SPF_Framework\Plugins\<PLUGIN_NAME>`
   and the Apps & Features entry.
4. **Deletes the uninstaller and icon** from `%LOCALAPPDATA%\Programs\<PLUGIN_NAME>`.

It **never** touches:

- `HKCU\Software\SPF_Framework` (the framework's own key and `DllPath*` values),
- other plugins under `spfPlugins\`,
- the framework DLL, assets or settings,
- the game files themselves.

---

## Reinstall & version rules

| Situation | Behavior |
| --- | --- |
| Same version installed | Plain reinstall, no prompts. |
| Older version installed | Normal upgrade, no prompts. |
| **Newer** version installed | Warning: "an installed version is newer — continue anyway?" (`Yes` proceeds, `No` aborts). |
| `PLUGIN_MIN_FW` newer than the framework on disk | Warning with an "install anyway" option. |

---

## Compiling

Install [NSIS](https://nsis.sourceforge.io/) (the compiler is `makensis`), then
from the folder that contains the script:

```bash
makensis plugin-installer.nsi
```

- Compiler: [nsis.sourceforge.io](https://nsis.sourceforge.io/) — main site,
  downloads and documentation.
- Sources & development: [github.com/NSIS-Dev](https://github.com/NSIS-Dev).
- Scripting reference used by this template:
  [Chapter 4 — Scripting Reference](https://nsis.sourceforge.io/Docs/Chapter4.html).

The result is written to `Output\<PLUGIN_NAME>-setup.exe`.

---

## Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| `File: "164×164.bmp" -> no files found` at compile | The script was saved without a UTF-8 BOM. Re-save as **UTF-8 with BOM**. |
| Compile error on a LangString | A language constant (e.g. `${LANG_UKRAINIAN}`) was misspelled, or you added a string for a language not loaded via `!insertmacro MUI_LANGUAGE`. |
| Game not listed on the Components page | SPF Framework is not installed for that game, or the game is not installed through any known Steam library. Install the framework first and re-run. |
| "SPF Framework required" page appears although the game runs fine | The DLL is not at `bin\win_x64\plugins\spf-framework.dll`, or the game folder was never registered. Reinstall the framework from the [releases page](https://github.com/TrackAndTruckDevs/SPF-Framework/releases). |
| Warning about a newer installed version | Intentional: the package is older than what is installed. Only continue if you really want to downgrade. |
| Apps & Features shows no icon | `icon.ico` is missing next to the script at compile time, or the `DisplayIcon` value was removed. |

---

## License

Use it, change it, ship it with your plugins — attribution to the SPF project is
appreciated but not required.
