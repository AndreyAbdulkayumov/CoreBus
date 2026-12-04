#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    printf 'Usage: bash %s\nGenerate the NuGet sources for the CoreBus Flatpak with the upstream generator.\n' "${0##*/}"
    exit 0
fi
if (( $# != 0 )); then
    printf 'Unexpected arguments. Run with --help for usage.\n' >&2
    exit 2
fi

if [[ $(uname -s) != Linux ]]; then
    printf 'Run on Linux after preparing the Flatpak dependencies.\n' >&2
    exit 1
fi
for tool in flatpak curl python3; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Required command not found: %s\n' "$tool" >&2
        exit 1
    fi
done
if ! python3 -c 'import sys; sys.exit(sys.version_info < (3, 10))'; then
    printf 'The upstream generator requires Python 3.10 or later.\n' >&2
    exit 1
fi

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)
cd -- "$repo_root"

work_root="$repo_root/Deploy/Artifacts/Flatpak"
mkdir -p -- "$work_root"
work_dir=$(mktemp -d "$work_root/nuget.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

generator_url=https://raw.githubusercontent.com/flatpak/flatpak-builder-tools/master/dotnet/flatpak-dotnet-generator.py
curl --fail --silent --show-error --location --retry 3 --proto '=https' --proto-redir '=https' \
    "$generator_url" --output "$work_dir/flatpak-dotnet-generator.py"

python3 "$work_dir/flatpak-dotnet-generator.py" "$work_dir/nuget-sources.json" \
    CoreBus.Desktop/CoreBus.Desktop.csproj --dotnet 10 --freedesktop 26.08 --runtime linux-x64 \
    --dotnet-args -p:Configuration=Release -p:SelfContained=false --artifacts-path "$work_dir/artifacts"

# The upstream tool may still emit JSON if dotnet restore fails.
python3 - "$work_dir/nuget-sources.json" "$work_dir/artifacts/obj/CoreBus.Desktop/project.assets.json" <<'PYTHON'
import json
import sys
from pathlib import Path

sources_path, assets_path = map(Path, sys.argv[1:])
if not assets_path.is_file():
    sys.exit("NuGet restore did not produce CoreBus.Desktop project assets.")
assets = json.loads(assets_path.read_text(encoding="utf-8-sig"))
if any(entry["level"] == "Error" for entry in assets.get("logs", [])):
    sys.exit("NuGet restore reported errors.")
packages = {
    package.lower().replace("/", ".") + ".nupkg"
    for package, details in assets["libraries"].items()
    if details["type"] == "package"
}
sources = {
    source["dest-filename"]
    for source in json.loads(sources_path.read_text(encoding="utf-8"))
}
if not packages or not packages <= sources:
    sys.exit("The generated sources do not cover the restored NuGet packages.")
print(f"Validated NuGet sources for {len(packages)} packages.")
PYTHON

destination="$repo_root/Deploy/Flatpak/nuget-sources.json"
mv -fT -- "$work_dir/nuget-sources.json" "$destination"
printf 'Generated %s\n' "$destination"
