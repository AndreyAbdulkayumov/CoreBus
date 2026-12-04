#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: bash %s [PATH_TO_MANIFEST]\nBuild, lint and install the CoreBus test Flatpak.\n' "${0##*/}"
}

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    usage
    exit 0
fi
if (( $# > 1 )); then
    usage >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
default_manifest="$script_dir/../io.github.andreyabdulkayumov.CoreBus.yaml"
exec bash "$script_dir/prepare-flathub.sh" --install "${1-$default_manifest}"
