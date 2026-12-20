#!/bin/sh
# Install Trackfolio on GNU/Linux or macOS with one command:
#
#   curl -fsSL https://evilchuck666.github.io/Trackfolio/install.sh | sh
#   wget -qO- https://evilchuck666.github.io/Trackfolio/install.sh | sh
#
# What it installs:
#   GNU/Linux, Arch and derivatives  the trackfolio-bin AUR package, with an AUR helper
#                                    (paru, yay, pikaur, trizen) or with makepkg
#   GNU/Linux, other distributions   the Trackfolio package with uv (and a uv-managed
#                                    Python), built from the latest release's source,
#                                    plus an application menu entry
#   macOS (Intel or Apple Silicon)   the release's executable as ~/Applications/Trackfolio.app
#
# Run it again to update. Windows uses install.ps1 instead.

set -eu

REPO="Evilchuck666/Trackfolio"
RELEASES="https://github.com/$REPO/releases"
RAW="https://raw.githubusercontent.com/$REPO"
AUR_PACKAGE="trackfolio-bin"
AUR_REPOSITORY="https://aur.archlinux.org/$AUR_PACKAGE.git"
PACKAGE="trackfolio"
PYTHON_VERSION="3.13"
UV_INSTALLER="https://astral.sh/uv/install.sh"
MACOS_APP="$HOME/Applications/Trackfolio.app"

WORKDIR=""

# --------------------------------------------------------------------------------------
# Common helpers
# --------------------------------------------------------------------------------------

say() {
    printf '==> %s\n' "$*"
}

warn() {
    printf 'warning: %s\n' "$*" >&2
}

die() {
    printf 'error: %s\n' "$*" >&2
    exit 1
}

has() {
    command -v "$1" >/dev/null 2>&1
}

# download URL DEST: save a file with curl or wget, whichever the system has.
download() {
    if has curl; then
        curl -fsSL --retry 3 -o "$2" "$1"
    elif has wget; then
        wget -q -O "$2" "$1"
    else
        die "Install curl or wget first."
    fi
}

# fetch_text URL: print a small text resource.
fetch_text() {
    if has curl; then
        curl -fsSL --retry 3 "$1"
    elif has wget; then
        wget -q -O - "$1"
    else
        die "Install curl or wget first."
    fi
}

# download_repo_file VERSION PATH DEST: a file of this repository at the release's tag,
# or from main when that tag predates the file.
download_repo_file() {
    download "$RAW/v$1/$2" "$3" 2>/dev/null || download "$RAW/main/$2" "$3"
}

# latest_version: the version of the latest GitHub release, without the v.
# releases/latest redirects to releases/tag/vX.Y.Z. Unlike the GitHub API, that has no
# per-IP limit for anonymous requests, which shared IPs (offices, CI) run into.
latest_version() {
    if has curl; then
        tag_url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$RELEASES/latest" 2>/dev/null) ||
            tag_url=""
        case "$tag_url" in
            */releases/tag/*)
                printf '%s' "${tag_url##*/releases/tag/}" | sed 's/^v//'
                return 0
                ;;
        esac
    fi
    fetch_text "https://api.github.com/repos/$REPO/releases/latest" |
        sed -n 's/^[[:space:]]*"tag_name":[[:space:]]*"v\{0,1\}\([^"]*\)".*/\1/p' |
        head -n 1
}

make_workdir() {
    WORKDIR=$(mktemp -d 2>/dev/null || mktemp -d -t trackfolio)
    trap 'rm -rf "$WORKDIR"' EXIT
    trap 'exit 130' INT TERM
}

# When this script comes through a pipe, its stdin is the script itself, so commands
# that ask questions read the terminal instead. Without one (CI), they must not ask.
tty_available() {
    # A subshell: a failed redirection must not stop this script.
    (true </dev/tty) 2>/dev/null
}

# run_interactive COMMAND...: run a command that may ask the user something.
run_interactive() {
    if tty_available; then
        "$@" </dev/tty
    else
        "$@"
    fi
}

# confirm_flag: --noconfirm for pacman-style tools when nobody can answer.
confirm_flag() {
    if tty_available; then
        printf ''
    else
        printf '%s' '--noconfirm'
    fi
}

os_release_value() {
    [ -r /etc/os-release ] || return 0
    # shellcheck disable=SC1091
    (. /etc/os-release && eval "printf '%s' \"\${$1:-}\"")
}

# --------------------------------------------------------------------------------------
# GNU/Linux: all distributions
# --------------------------------------------------------------------------------------

# Trackfolio is built and tested for x86_64 only, and trackfolio-bin is an x86_64 package.
linux_require_x86_64() {
    case "$(uname -m)" in
        x86_64 | amd64) ;;
        *) die "Trackfolio needs an x86_64 PC on GNU/Linux: its packages are built for x86_64 only." ;;
    esac
}

linux_is_arch_based() {
    for word in $(os_release_value ID) $(os_release_value ID_LIKE); do
        [ "$word" = "arch" ] && return 0
    done
    has pacman && has makepkg
}

# --------------------------------------------------------------------------------------
# GNU/Linux: Arch Linux and derivatives (AUR package)
# --------------------------------------------------------------------------------------

arch_find_aur_helper() {
    for helper in paru yay pikaur trizen; do
        if has "$helper"; then
            printf '%s' "$helper"
            return 0
        fi
    done
    return 1
}

arch_install_with_helper() {
    say "Installing $AUR_PACKAGE from the AUR with $1"
    # shellcheck disable=SC2046  # an empty flag must vanish
    run_interactive "$1" -S --needed $(confirm_flag) "$AUR_PACKAGE"
}

# arch_aur_version DIR: pkgver-pkgrel of the AUR package cloned in DIR.
arch_aur_version() {
    pkgver=$(sed -n 's/^[[:space:]]*pkgver = //p' "$1/.SRCINFO" | head -n 1)
    pkgrel=$(sed -n 's/^[[:space:]]*pkgrel = //p' "$1/.SRCINFO" | head -n 1)
    printf '%s-%s' "$pkgver" "$pkgrel"
}

arch_installed_version() {
    pacman -Q "$AUR_PACKAGE" 2>/dev/null | awk '{ print $2 }'
}

arch_install_with_makepkg() {
    say "No AUR helper found: building $AUR_PACKAGE with makepkg"
    if ! has makepkg || ! has fakeroot || ! has git; then
        say "Installing base-devel and git (makepkg and the AUR need them)"
        # shellcheck disable=SC2046
        run_interactive sudo pacman -S --needed $(confirm_flag) base-devel git
    fi
    git clone --quiet --depth 1 "$AUR_REPOSITORY" "$WORKDIR/$AUR_PACKAGE"
    if [ "$(arch_aur_version "$WORKDIR/$AUR_PACKAGE")" = "$(arch_installed_version)" ]; then
        say "$AUR_PACKAGE $(arch_installed_version) is up to date."
        return 0
    fi
    # makepkg checks the release's checksums from the AUR PKGBUILD, installs the
    # dependencies with pacman and then the package itself.
    # shellcheck disable=SC2046
    (cd "$WORKDIR/$AUR_PACKAGE" && run_interactive makepkg -si --needed $(confirm_flag))
}

arch_install() {
    if [ "$(id -u)" -eq 0 ]; then
        die "Run this as your normal user, not root: it uses sudo when it needs to."
    fi
    if helper=$(arch_find_aur_helper); then
        arch_install_with_helper "$helper"
    else
        arch_install_with_makepkg
    fi
    pacman -Q "$AUR_PACKAGE" >/dev/null 2>&1 || die "$AUR_PACKAGE did not get installed."
    say "Installed $(pacman -Q "$AUR_PACKAGE"), with its application menu entry and icon."
    say "Open Trackfolio from your application menu, or run: trackfolio"
    say "To uninstall: sudo pacman -R $AUR_PACKAGE"
}

# --------------------------------------------------------------------------------------
# GNU/Linux: other distributions (Python package with uv)
# --------------------------------------------------------------------------------------

UV=""

linux_ensure_uv() {
    if has uv; then
        UV=$(command -v uv)
    elif [ -x "$HOME/.local/bin/uv" ]; then
        UV="$HOME/.local/bin/uv"
    else
        say "Installing uv (https://docs.astral.sh/uv/) to run Trackfolio on Python $PYTHON_VERSION"
        download "$UV_INSTALLER" "$WORKDIR/uv-install.sh"
        sh "$WORKDIR/uv-install.sh" --quiet </dev/null
        for candidate in "${XDG_BIN_HOME:-}/uv" "$HOME/.local/bin/uv" "$HOME/.cargo/bin/uv"; do
            if [ -x "$candidate" ]; then
                UV="$candidate"
                break
            fi
        done
        [ -n "$UV" ] || die "uv was installed, but its executable was not found."
    fi
}

linux_tool_python() {
    printf '%s/%s/bin/python' "$("$UV" tool dir)" "$PACKAGE"
}

linux_installed_version() {
    "$(linux_tool_python)" -I -c \
        "from importlib.metadata import version; print(version('$PACKAGE'))" 2>/dev/null
}

# Trackfolio is not on PyPI, so uv builds its wheel from the release's source archive,
# with the GUI extra (PySide6). The other dependencies come from PyPI.
linux_install_package() {
    version=$1
    if [ "$(linux_installed_version || true)" = "$version" ]; then
        say "Trackfolio $version is up to date."
        return 0
    fi
    say "Installing Trackfolio $version with uv (built from the release's source)"
    "$UV" tool install --force --python "$PYTHON_VERSION" \
        "${PACKAGE}[gui] @ https://github.com/$REPO/archive/refs/tags/v$version.tar.gz"
}

# The icon ships inside the package, as trackfolio/resources/icons/app.svg; find it
# without importing the application.
linux_package_icon() {
    tool_python=$(linux_tool_python)
    [ -x "$tool_python" ] || return 1
    "$tool_python" -I -c "
import importlib.util, pathlib
spec = importlib.util.find_spec('trackfolio')
print(pathlib.Path(spec.origin).parent / 'resources' / 'icons' / 'app.svg')"
}

# Quote a path for the Exec key of a .desktop file.
linux_desktop_quote() {
    printf '"%s"' "$(printf '%s' "$1" | sed 's/[\\"`$]/\\&/g')"
}

# The same entry and icon names as the AUR package (packaging/aur/trackfolio.desktop),
# with the full path of the command, since uv's bin folder may not be in the menu's PATH.
linux_create_menu_entry() {
    data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
    executable="$("$UV" tool dir --bin)/trackfolio"
    [ -x "$executable" ] || die "$executable is missing after the installation."

    icon_dir="$data_home/icons/hicolor/scalable/apps"
    mkdir -p "$icon_dir" "$data_home/applications"
    if icon=$(linux_package_icon) && [ -f "$icon" ]; then
        cp "$icon" "$icon_dir/trackfolio.svg"
    else
        warn "Could not find Trackfolio's icon; the menu entry will use a generic one."
    fi

    cat >"$data_home/applications/trackfolio.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Trackfolio
Comment=Manage your music catalog and audio metadata
TryExec=$executable
Exec=$(linux_desktop_quote "$executable")
Icon=trackfolio
Terminal=false
Categories=AudioVideo;Audio;
Keywords=music;tags;metadata;albums;
StartupNotify=true
EOF

    if has update-desktop-database; then
        update-desktop-database -q "$data_home/applications" 2>/dev/null || true
    fi
    if has gtk-update-icon-cache && [ -f "$data_home/icons/hicolor/index.theme" ]; then
        gtk-update-icon-cache -q -t "$data_home/icons/hicolor" 2>/dev/null || true
    fi
    say "Added Trackfolio to your application menu."
}

# linux_has_library SONAME: whether ldconfig lists the 64-bit SONAME.
linux_has_library() {
    for ldconfig in ldconfig /sbin/ldconfig /usr/sbin/ldconfig; do
        if has "$ldconfig"; then
            "$ldconfig" -p 2>/dev/null | grep -qF "$1 (libc6,x86-64)" && return 0
            return 1
        fi
    done
    return 0 # can't tell, so don't warn
}

# PySide6 brings Qt, but Qt loads OpenGL, fonts and its X11 support from the system.
# Desktops usually have them, except often libxcb-cursor. Each line: the library, then
# the package that provides it on Debian/Ubuntu, Fedora and openSUSE.
QT_LIBRARIES="
libxcb-cursor.so.0 libxcb-cursor0 xcb-util-cursor libxcb-cursor0
libEGL.so.1 libegl1 libglvnd-egl libEGL1
libGL.so.1 libgl1 libglvnd-glx libGL1
libfontconfig.so.1 libfontconfig1 fontconfig libfontconfig1
libxkbcommon-x11.so.0 libxkbcommon-x11-0 libxkbcommon-x11 libxkbcommon-x11-0
libxcb-icccm.so.4 libxcb-icccm4 xcb-util-wm libxcb-icccm4
libxcb-keysyms.so.1 libxcb-keysyms1 xcb-util-keysyms libxcb-keysyms1
libxcb-image.so.0 libxcb-image0 xcb-util-image libxcb-image0
libxcb-render-util.so.0 libxcb-render-util0 xcb-util-renderutil libxcb-render-util0
"

# The Python package can't install system libraries, so only point them out.
linux_check_libraries() {
    family=" $(os_release_value ID) $(os_release_value ID_LIKE) "
    case "$family" in
        *" debian "* | *" ubuntu "*) column=2 manager="sudo apt install" ;;
        *" fedora "*) column=3 manager="sudo dnf install" ;;
        *" suse "* | *" opensuse "*) column=4 manager="sudo zypper install" ;;
        *) column="" manager="" ;;
    esac
    missing=""
    packages=""
    while read -r library debian fedora suse; do
        [ -n "$library" ] || continue
        linux_has_library "$library" && continue
        missing="$missing $library"
        case "$column" in
            2) packages="$packages $debian" ;;
            3) packages="$packages $fedora" ;;
            4) packages="$packages $suse" ;;
        esac
    done <<EOF
$QT_LIBRARIES
EOF
    [ -n "$missing" ] || return 0
    warn "Qt needs these libraries to open Trackfolio's window:$missing"
    if [ -n "$manager" ]; then
        warn "Install them with: $manager$packages"
    else
        warn "Install them with your distribution's package manager."
    fi
}

# The command lives in uv's bin folder; say so if PATH lacks it.
linux_check_path() {
    bin_dir=$("$UV" tool dir --bin)
    case ":$PATH:" in
        *":$bin_dir:"*) ;;
        *) warn "$bin_dir is not in your PATH yet. Open a new terminal, or run: $UV tool update-shell" ;;
    esac
}

linux_install_other() {
    version=$(latest_version) || true
    [ -n "$version" ] || die "Could not find the latest Trackfolio release."
    linux_ensure_uv
    linux_install_package "$version"
    linux_create_menu_entry
    linux_check_libraries
    linux_check_path
    data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
    say "Installed Trackfolio $(linux_installed_version)."
    say "Open Trackfolio from your application menu, or run: trackfolio"
    say "To uninstall: $UV tool uninstall $PACKAGE && rm -f" \
        "$data_home/applications/trackfolio.desktop" \
        "$data_home/icons/hicolor/scalable/apps/trackfolio.svg"
}

# --------------------------------------------------------------------------------------
# macOS (Intel or Apple Silicon)
# --------------------------------------------------------------------------------------

# arm64 or x64. hw.optional.arm64 is 1 on Apple Silicon even when this shell runs
# under Rosetta, where uname -m says x86_64.
macos_arch() {
    if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
        printf 'arm64'
    else
        printf 'x64'
    fi
}

# macos_download_release ARCH: download, verify and extract the release package.
macos_download_release() {
    package="Trackfolio-macos-$1.zip"
    say "Downloading $package"
    download "$RELEASES/latest/download/$package" "$WORKDIR/$package"
    download "$RELEASES/latest/download/SHA256SUMS.txt" "$WORKDIR/SHA256SUMS.txt"

    expected=$(awk -v name="$package" '$2 == name || $2 == "*" name { print $1 }' "$WORKDIR/SHA256SUMS.txt")
    actual=$(shasum -a 256 "$WORKDIR/$package" | awk '{ print $1 }')
    [ -n "$expected" ] || die "SHA256SUMS.txt has no checksum for $package."
    [ "$expected" = "$actual" ] || die "Checksum mismatch for $package; try again."

    ditto -x -k "$WORKDIR/$package" "$WORKDIR/extracted"
    [ -f "$WORKDIR/extracted/Trackfolio" ] || die "$package does not contain Trackfolio."
}

# macos_create_icon VERSION ICNS: the 1024-pixel icon in packaging/icons at every size
# macOS uses, made with sips and packed with iconutil (both part of macOS).
macos_create_icon() {
    png="$WORKDIR/trackfolio.png"
    iconset="$WORKDIR/trackfolio.iconset"
    download_repo_file "$1" packaging/icons/trackfolio.png "$png" || return 1
    mkdir -p "$iconset"
    for size in 16 32 128 256 512; do
        sips -z "$size" "$size" "$png" --out "$iconset/icon_${size}x${size}.png" >/dev/null ||
            return 1
        sips -z $((size * 2)) $((size * 2)) "$png" \
            --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null || return 1
    done
    iconutil -c icns -o "$2" "$iconset"
}

# macos_create_app VERSION: wrap the executable in an .app bundle, so it shows up in
# Launchpad, Spotlight and Finder like any other application.
macos_create_app() {
    say "Installing $MACOS_APP"
    rm -rf "$MACOS_APP"
    mkdir -p "$MACOS_APP/Contents/MacOS" "$MACOS_APP/Contents/Resources"
    mv "$WORKDIR/extracted/Trackfolio" "$MACOS_APP/Contents/MacOS/Trackfolio"
    chmod 755 "$MACOS_APP/Contents/MacOS/Trackfolio"
    if ! macos_create_icon "$1" "$MACOS_APP/Contents/Resources/trackfolio.icns"; then
        warn "Could not create Trackfolio's icon; the app will use a generic one."
    fi

    cat >"$MACOS_APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Trackfolio</string>
    <key>CFBundleDisplayName</key>
    <string>Trackfolio</string>
    <key>CFBundleIdentifier</key>
    <string>io.github.evilchuck666.trackfolio</string>
    <key>CFBundleExecutable</key>
    <string>Trackfolio</string>
    <key>CFBundleIconFile</key>
    <string>trackfolio</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$1</string>
    <key>CFBundleVersion</key>
    <string>$1</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.music</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

    # Downloaded with curl, it carries no quarantine flag; clear any just in case.
    xattr -cr "$MACOS_APP" 2>/dev/null || true
    lsregister="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
    if [ -x "$lsregister" ]; then
        "$lsregister" -f "$MACOS_APP" 2>/dev/null || true
    fi
}

macos_install() {
    arch=$(macos_arch)
    version=$(latest_version) || true
    [ -n "$version" ] || die "Could not find the latest Trackfolio release."
    macos_download_release "$arch"
    macos_create_app "$version"
    say "Installed Trackfolio $version ($arch)."
    say "Open it from Launchpad, Spotlight or $MACOS_APP"
    say "To uninstall: rm -rf \"$MACOS_APP\""
}

# --------------------------------------------------------------------------------------
# Entry point
# --------------------------------------------------------------------------------------

main() {
    make_workdir
    case "$(uname -s)" in
        Linux)
            linux_require_x86_64
            if linux_is_arch_based; then
                arch_install
            else
                linux_install_other
            fi
            ;;
        Darwin)
            macos_install
            ;;
        *)
            die "This script supports GNU/Linux and macOS. On Windows, run in PowerShell:" \
                "irm https://evilchuck666.github.io/Trackfolio/install.ps1 | iex"
            ;;
    esac
}

main "$@"
