# 🎵 Trackfolio

![Platform](https://img.shields.io/badge/platform-GNU%2FLinux%20%7C%20Windows%20%7C%20macOS-blue)
![Python](https://img.shields.io/badge/python-3.13-blue)
![PySide6](https://img.shields.io/badge/PySide6-6.11.2-blue)
[![License](https://img.shields.io/badge/license-GPLv3-green)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/Evilchuck666/Trackfolio?label=download&sort=semver)](https://github.com/Evilchuck666/Trackfolio/releases/latest)
[![Build and tests](https://github.com/Evilchuck666/Trackfolio/actions/workflows/release.yaml/badge.svg?branch=main)](https://github.com/Evilchuck666/Trackfolio/actions/workflows/release.yaml)

**Give your music its details back.**

Trackfolio is a desktop application for organizing the metadata of your FLAC
and MP3 collection. Browse artists, albums and songs, correct their details,
and write the changes back to your music on GNU/Linux, Windows or macOS.

🌐 **Website:** https://evilchuck666.github.io/Trackfolio/

<!-- SCREENSHOTS:START -->
## 📸 Screenshots

![Trackfolio — qt-window](site/assets/screenshots/songs.png)

Trackfolio Songs view with nine generated sample tracks. All artists and albums are fictional.

<details>
<summary>More screenshots</summary>

![Trackfolio — qt-window](site/assets/screenshots/albums.png)

Trackfolio Albums view of the generated sample library.

![Trackfolio — qt-window](site/assets/screenshots/artists.png)

Trackfolio Artists view of the generated sample library.

</details>

<!-- SCREENSHOTS:END -->

## 🧩 Why Trackfolio?

A music collection can have inconsistent artist names, missing years, different
genres for the same album, or covers that never made it into the audio files.

Trackfolio brings those details into a local catalog. You can review and edit
them even when the music drive is disconnected, then write the saved changes
to the files when you are ready.

## ✨ Features

- Imports FLAC and MP3 folders into a local `.tfo` catalog.
- Groups your collection into **Artists**, **Albums** and **Songs** views.
- Searches songs by words, phrases, regular expressions and filters such as `artist:abbath`, `title:%live%`, `genre:metal,rock`, `year:1990..1999`, `has:lyrics` or `is:instrumental`, and orders them with `sort:artist,-year` or by clicking a column, with a syntax menu and autocompletion.
- Edits titles, artists, albums, years, track/disc numbers, genres and lyrics, and marks songs as instrumental (stored only in the catalog).
- Applies shared changes to an album or a selection of songs.
- Embeds local JPG/PNG covers, with a preview and a choice when several exist.
- Updates existing `album.nfo` files when writing tags.
- Shows write progress and reports, with backups retained if an operation fails
  or is canceled.

## 📥 Download

### ⚡ Quick install

One command installs the latest Trackfolio and adds it to your application menu.

**GNU/Linux and macOS**, in a terminal:

```bash
curl -fsSL https://evilchuck666.github.io/Trackfolio/install.sh | sh
# or: wget -qO- https://evilchuck666.github.io/Trackfolio/install.sh | sh
```

**Windows**, in PowerShell:

```powershell
irm https://evilchuck666.github.io/Trackfolio/install.ps1 | iex
```

What the scripts install:

- **Arch Linux and derivatives:** the `trackfolio-bin` AUR package, with your
  AUR helper (paru, yay, pikaur or trizen) or with `makepkg`.
- **Other GNU/Linux distributions:** Trackfolio built from the release's source
  with [uv](https://docs.astral.sh/uv/), which also provides Python 3.13, plus a
  menu entry. If a system library that Qt needs is missing, the script tells you
  how to install it.
- **macOS:** `Trackfolio.app` in your `Applications` folder, for Intel or Apple
  Silicon.
- **Windows:** `Trackfolio.exe` in `%LOCALAPPDATA%\Programs\Trackfolio`, with
  shortcuts in the Start menu and on the desktop.

Run the command again to update. You can read
[install.sh](site/install.sh) and [install.ps1](site/install.ps1) before
running them.

### 📦 Manual download

| Platform | Latest stable release |
| --- | --- |
| GNU/Linux x64 | [Download](https://github.com/Evilchuck666/Trackfolio/releases/latest/download/Trackfolio-linux-x64.tar.gz) |
| Windows x64 | [Download](https://github.com/Evilchuck666/Trackfolio/releases/latest/download/Trackfolio-windows-x64.zip) |
| macOS Intel | [Download](https://github.com/Evilchuck666/Trackfolio/releases/latest/download/Trackfolio-macos-x64.zip) |
| macOS Apple Silicon | [Download](https://github.com/Evilchuck666/Trackfolio/releases/latest/download/Trackfolio-macos-arm64.zip) |

[Release notes](https://github.com/Evilchuck666/Trackfolio/releases/latest) · [SHA256SUMS.txt](https://github.com/Evilchuck666/Trackfolio/releases/latest/download/SHA256SUMS.txt)

Extract the package and open **Trackfolio**. Standalone builds include Python
and Qt, so you do not need to install them. GNU/Linux supports X11 and Wayland and
still needs compatible system libraries. Packages are unsigned; macOS builds
are native executables rather than `.app` bundles.

See [platform requirements](TECHNICAL_GUIDE.md#intended-compatibility) and
[standalone builds](docs/standalone-build.md) for compatibility and verification.
Arch Linux packaging is covered in the [AUR guide](docs/aur-publishing.md).

## 🚀 Getting started

1. Open **Trackfolio** from your application menu, Launchpad or Start menu if
   you used the [quick install](#-quick-install) command. Otherwise, extract the
   package and open **Trackfolio** (`Trackfolio.exe` on Windows), or start it
   from source using the commands below.
2. Click **Import music…**, choose your music folder and create a catalog.
   Use **Open catalog…** if you already have a `.tfo` file.
3. Browse **Artists**, **Albums** or **Songs** and select what you want to edit.
4. Save your corrections in the catalog.
5. When ready, choose **Write tags…** or **Write album tags…**, review the list
   and confirm the write.

**Saving an edit updates the catalog. Writing tags updates the music files.**
The original files must be accessible for tag writing.

### Run from source

Clone or download the repository and enter its root folder:

```sh
git clone https://github.com/Evilchuck666/Trackfolio.git
cd Trackfolio
```

**GNU/Linux and macOS:**

```sh
bash setup.sh --skip-editor
bash setup.sh --run-uv run --locked --extra gui trackfolio
```

**Windows, from PowerShell:**

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 --skip-editor
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 --run-uv run --locked --extra gui trackfolio
```

Setup downloads compatible uv and Python if needed and creates the project's
`.venv` from the lockfile. Internet access is required for initial setup; you do
not need to install Python beforehand or activate the environment yourself.

## 💾 Your catalog and music

The catalog stores metadata and album artwork locally. Browsing it does not
require the original audio files; artist photos are loaded from their folders
when available. Trackfolio remembers the last catalog you opened.

Writing tags uses each song's saved values. Local cover images can replace
embedded front covers; without an image, the existing cover is preserved.
Existing `album.nfo` files are updated, but missing ones are not created.

**Reimporting music replaces catalog metadata with the file tags**, so write
corrections to your files before reimporting if you want to keep them. Successful
write batches remove backups from the affected `.trackfolio-backups` folders;
errors and cancellation retain them. See the [tag-writing and recovery guide](docs/tag-writing.md)
for the full behavior.

## 📚 Learn more

- [Technical guide](TECHNICAL_GUIDE.md): setup, catalog behavior, development,
  verification and packaging.
- [Album view](docs/album-view.md) and [artist view](docs/artist-view.md): grouping
  rules and editing behavior.
- [Contributing](CONTRIBUTING.md): project conventions and development workflow.
- [Validation record](VALIDATION.md): tested configurations and known limits.

Built with **Python**, **Qt 6 / PySide6** and **SQLite**.

## ⚖️ License

Trackfolio is free software released under the **GNU General Public License v3.0** (GPL-3.0). See [LICENSE](LICENSE).
