#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: bash %s PATH_TO_MANIFEST\nBuild and lint a Flathub submission candidate locally.\n' "${0##*/}"
}

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi
if (( $# != 1 )); then
    usage >&2
    exit 2
fi
case $1 in
    *.yaml|*.yml|*.json) ;;
    *) printf 'Expected a Flatpak manifest in YAML or JSON format.\n' >&2; exit 2 ;;
esac
if [[ ! -f $1 || ! -r $1 ]]; then
    printf 'Manifest is missing or unreadable: %s\n' "$1" >&2
    exit 2
fi
if [[ $(uname -s) != Linux ]] || ! command -v flatpak >/dev/null; then
    printf 'Run this script on Linux with Flatpak installed.\n' >&2
    exit 1
fi

manifest=$(realpath -- "$1")
manifest_dir=$(dirname -- "$manifest")
repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
output_dir="$repo_root/Deploy/Artifacts/Flatpak"
builder=org.flatpak.Builder

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
if ! flatpak info --user "$builder" >/dev/null 2>&1; then
    flatpak install --user --noninteractive flathub "$builder"
fi

mkdir -p -- "$output_dir"
work_dir=$(mktemp -d "$output_dir/preflight.XXXXXXXX")
printf 'Build directory: %s\n' "$work_dir"
# flathub-build writes to builddir and repo in its working directory.
flatpak run --user --filesystem="$manifest_dir:ro" --cwd="$manifest_dir" \
    --command=flatpak-builder-lint "$builder" manifest "$manifest"
flatpak run --user --filesystem="$manifest_dir:ro" --filesystem="$work_dir" --cwd="$work_dir" \
    --command=flathub-build "$builder" "$manifest"
flatpak run --user --filesystem="$work_dir:ro" \
    --command=flatpak-builder-lint "$builder" repo "$work_dir/repo"

printf '\nValidated Flatpak repository: %s/repo\n' "$work_dir"
