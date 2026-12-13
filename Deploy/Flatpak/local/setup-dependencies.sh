#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    printf 'Usage: bash %s\nInstall or update the Linux tools for building and checking CoreBus Flatpaks.\n' "${0##*/}"
    exit 0
fi
if (( $# != 0 )); then
    printf 'Unexpected arguments. Run with --help for usage.\n' >&2
    exit 2
fi
if [[ $(uname -s) != Linux ]]; then
    printf 'Run this script on Linux.\n' >&2
    exit 1
fi
if (( EUID == 0 )); then
    printf 'Run this script as your desktop user. It uses sudo for system packages.\n' >&2
    exit 1
fi

runtime_version=26.08

if command -v apt-get >/dev/null; then
    sudo apt-get update
    sudo apt-get install flatpak git curl python3 ca-certificates
elif command -v dnf >/dev/null; then
    sudo dnf --refresh --best install flatpak git /usr/bin/curl python3 ca-certificates
else
    printf 'Install system packages with your distribution tools. Checking the required commands.\n'
fi

for tool in flatpak git curl python3; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Required command not found: %s\n' "$tool" >&2
        exit 1
    fi
done

arch=$(flatpak --default-arch)
if [[ $arch != x86_64 ]]; then
    printf 'CoreBus Flatpak builds require x86_64 (detected: %s).\n' "$arch" >&2
    exit 1
fi

printf '\nInstalling or updating the user Flatpak build dependencies\n'
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user --noninteractive --or-update --arch="$arch" flathub \
    org.flatpak.Builder//stable \
    "org.freedesktop.Platform//$runtime_version" \
    "org.freedesktop.Sdk//$runtime_version" \
    "org.freedesktop.Sdk.Extension.dotnet10//$runtime_version"

printf '\nDependencies are ready. Run from the CoreBus directory:\n  bash Deploy/Flatpak/generate-nuget-sources.sh\n  bash Deploy/Flatpak/local/install-local.sh\n'
