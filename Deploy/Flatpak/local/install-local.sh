#!/usr/bin/env bash
set -euo pipefail

readonly MANIFEST_NAME='io.github.andreyabdulkayumov.CoreBus.yaml'

usage() {
    printf 'Usage: bash %s\nBuild, lint and install the CoreBus test Flatpak.\n' "${0##*/}"
}

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi

if (( $# != 0 )); then
    usage >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)

manifest_path="$script_dir/../$MANIFEST_NAME"
if [[ ! -f $manifest_path || ! -r $manifest_path ]]; then
    printf 'Manifest is missing or unreadable: %s\n' "$manifest_path" >&2
    exit 2
fi
if [[ $(uname -s) != Linux ]] || ! command -v flatpak >/dev/null; then
    printf 'Run this script on Linux with Flatpak installed.\n' >&2
    exit 1
fi

manifest=$(realpath -- "$manifest_path")
manifest_dir=$(dirname -- "$manifest")
repo_root=$(cd -- "$script_dir/../../.." && pwd -P)
output_dir="$repo_root/Deploy/Artifacts/Flatpak"
builder=org.flatpak.Builder

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
if ! flatpak info --user "$builder" >/dev/null 2>&1; then
    flatpak install --user --noninteractive flathub "$builder"
fi

mkdir -p -- "$output_dir"
work_dir=$(mktemp -d "$output_dir/preflight.XXXXXXXX")
repo_dir="$work_dir/repo"
printf 'Build directory: %s\n' "$work_dir"

# Manifest lint and flathub-build both need a writable directory for Flatpak Builder state.
flatpak run --user --filesystem="$manifest_dir:ro" --filesystem="$work_dir" --cwd="$work_dir" \
    --command=flatpak-builder-lint "$builder" manifest "$manifest"
# Avoid FUSE mounts for the cache when running the builder inside Flatpak.
flatpak run --user --filesystem="$manifest_dir:ro" --filesystem="$work_dir" --cwd="$work_dir" \
    --command=flathub-build "$builder" --disable-rofiles-fuse --default-branch=test "$manifest"
flatpak run --user --filesystem="$work_dir:ro" \
    --command=flatpak-builder-lint "$builder" repo "$repo_dir"

printf '\nValidated Flatpak repository: %s\n' "$repo_dir"

# Flathub requires the manifest filename to match the application ID.
app_id=${MANIFEST_NAME%.yaml}
current_ref=$(flatpak info --user --show-ref "$app_id" 2>/dev/null || true)
test_ref="$app_id//test"
flatpak install --user --noninteractive --reinstall --app "$repo_dir" "$test_ref"

# Installing a new branch can make it the default launcher.
if [[ $current_ref == app/"$app_id"/* && $current_ref != */test ]]; then
    flatpak make-current --user "$app_id" "${current_ref##*/}"
fi
printf '\nRun: flatpak run --user %s\n' "$test_ref"
