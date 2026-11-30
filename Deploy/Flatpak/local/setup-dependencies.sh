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

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)
cd -- "$repo_root"
sdk_dir="${XDG_DATA_HOME:-$HOME/.local/share}/corebus/dotnet"
runtime_version=26.08

if command -v apt-get >/dev/null; then
    sudo apt-get update
    # Resolve the runtime packages for this release without installing development headers.
    runtime_deps=$(LC_ALL=C apt-cache depends libicu-dev libssl-dev)
    icu_package=$(awk '$1 == "Depends:" && $2 ~ /^libicu[0-9]+$/ {print $2; exit}' <<< "$runtime_deps")
    ssl_package=$(awk '$1 == "Depends:" && $2 ~ /^libssl[0-9]+(t64)?$/ {print $2; exit}' <<< "$runtime_deps")
    if [[ -z $icu_package || -z $ssl_package ]]; then
        printf 'Cannot find the ICU and OpenSSL runtime packages for .NET 10 in APT.\n' >&2
        exit 1
    fi
    sudo apt-get install flatpak git curl tar gzip python3 ca-certificates \
        libc6 libgcc-s1 libgssapi-krb5-2 "$icu_package" "$ssl_package" libstdc++6 tzdata zlib1g
elif command -v dnf >/dev/null; then
    sudo dnf --refresh --best install flatpak git /usr/bin/curl tar gzip python3 ca-certificates \
        glibc libgcc krb5-libs libicu openssl-libs libstdc++ tzdata zlib
else
    printf 'Install system packages with your distribution tools. Checking the required commands.\n'
fi

for tool in flatpak git curl tar gzip python3; do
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

work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

printf '\nInstalling or updating .NET 10 SDK in %s\n' "$sdk_dir"
curl --fail --silent --show-error --location --retry 3 --proto '=https' --proto-redir '=https' \
    https://dot.net/v1/dotnet-install.sh --output "$work_dir/dotnet-install.sh"
bash "$work_dir/dotnet-install.sh" --channel 10.0 --install-dir "$sdk_dir" --no-path
"$sdk_dir/dotnet" --version

printf '\nRestoring CoreBus NuGet dependencies for %s\n' "$rid"
"$sdk_dir/dotnet" restore "$repo_root/CoreBus.Desktop/CoreBus.Desktop.csproj" \
    --runtime "$rid" --artifacts-path "$work_dir/artifacts" \
    -p:Configuration=Release -p:SelfContained=true -p:PublishSingleFile=true

printf '\nInstalling or updating the user Flatpak build dependencies\n'
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user --noninteractive --or-update --arch="$arch" flathub \
    org.flatpak.Builder//stable \
    "org.freedesktop.Platform//$runtime_version" \
    "org.freedesktop.Sdk//$runtime_version" \
    "org.freedesktop.Sdk.Extension.dotnet10//$runtime_version"

printf '\nDependencies are ready. Run from the CoreBus directory:\n  bash Deploy/Flatpak/local/generate-nuget-sources.sh\n  bash Deploy/Flatpak/local/install-local.sh\n'
