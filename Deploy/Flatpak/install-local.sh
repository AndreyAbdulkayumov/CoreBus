#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    printf 'Usage: bash %s\nBuild and install a local CoreBus Flatpak from this checkout.\n' "${0##*/}"
    exit 0
fi
if (( $# != 0 )); then
    printf 'Unexpected arguments. Run with --help for usage.\n' >&2
    exit 2
fi

if [[ $(uname -s) != Linux ]]; then
    printf 'Run this script on Linux with Flatpak and the .NET 10 SDK.\n' >&2
    exit 1
fi
dotnet_sdk="${XDG_DATA_HOME:-$HOME/.local/share}/corebus/dotnet/dotnet"
if [[ ! -x $dotnet_sdk ]]; then
    dotnet_sdk=dotnet
fi
for tool in flatpak "$dotnet_sdk"; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Required command not found: %s\n' "$tool" >&2
        exit 1
    fi
done

arch=$(flatpak --default-arch)
case $arch in
    x86_64) rid=linux-x64 ;;
    aarch64) rid=linux-arm64 ;;
    *) printf 'Unsupported architecture: %s\n' "$arch" >&2; exit 1 ;;
esac

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
output_dir="$repo_root/Deploy/Artifacts/Flatpak"
app_id=io.github.andreyabdulkayumov.CoreBusLocal
branch=local
runtime_version=26.08
runtime_repo=https://dl.flathub.org/repo/flathub.flatpakrepo
sdk=org.freedesktop.Sdk
platform=org.freedesktop.Platform

mkdir -p -- "$output_dir"
work_dir=$(mktemp -d "$output_dir/local.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

"$dotnet_sdk" publish "$repo_root/CoreBus.Desktop/CoreBus.Desktop.csproj" \
    --configuration Release --runtime "$rid" --self-contained true \
    -p:PublishSingleFile=true --artifacts-path "$work_dir/dotnet" \
    --output "$work_dir/publish"

flatpak remote-add --user --if-not-exists flathub "$runtime_repo"
for ref in "$sdk//$runtime_version" "$platform//$runtime_version"; do
    if ! flatpak info --arch="$arch" "$ref" >/dev/null 2>&1; then
        flatpak install --user --noninteractive --arch="$arch" flathub "$ref"
    fi
done

build_dir="$work_dir/build"
flatpak build-init --arch="$arch" "$build_dir" "$app_id" "$sdk" "$platform" "$runtime_version"
app_dir="$build_dir/files"
install -d "$app_dir/bin" "$app_dir/lib/corebus" "$app_dir/share/applications"
cp -a -- "$work_dir/publish/." "$app_dir/lib/corebus/"
chmod +x "$app_dir/lib/corebus/CoreBus"
install -Dm644 "$repo_root/LICENSE.md" "$app_dir/share/licenses/$app_id/LICENSE.md"
install -Dm644 "$repo_root/Deploy/Chocolatey/MainLogo.png" \
    "$app_dir/share/icons/hicolor/256x256/apps/$app_id.png"

cat > "$app_dir/bin/corebus" <<'LAUNCHER'
#!/bin/sh
# CoreBus resolves its data directory through .NET's MyDocuments folder.
export XDG_DOCUMENTS_DIR="$XDG_DATA_HOME"
exec /app/lib/corebus/CoreBus "$@"
LAUNCHER
chmod +x "$app_dir/bin/corebus"

cat > "$app_dir/share/applications/$app_id.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=CoreBus (local)
Exec=corebus
Icon=$app_id
Terminal=false
Categories=Utility;
DESKTOP

flatpak build-finish --command=corebus --socket=x11 --share=ipc --device=dri \
    --share=network "$build_dir"
flatpak build-export --arch="$arch" "$work_dir/repo" "$build_dir" "$branch"

bundle="$output_dir/CoreBus-local-$arch.flatpak"
flatpak build-bundle --arch="$arch" --runtime-repo="$runtime_repo" \
    "$work_dir/repo" "$work_dir/CoreBus.flatpak" "$app_id" "$branch"
flatpak install --user --noninteractive --reinstall --bundle "$work_dir/CoreBus.flatpak"
mv -f -- "$work_dir/CoreBus.flatpak" "$bundle"

printf '\nBundle: %s\nRun: flatpak run --user %s//%s\n' "$bundle" "$app_id" "$branch"
