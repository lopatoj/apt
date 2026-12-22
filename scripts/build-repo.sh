#!/usr/bin/env bash
# Build a signed apt repository from a directory of .debs.
# Each .deb goes to the codename its Debian version ends with
# (bloom versions look like 2.0.2-0noble).
# Usage: build-repo.sh <debs-dir> <output-dir>
#   SKIP_SIGNING=1  build unsigned (local testing only)
#   BUILD_ID=...    written to build-id.txt so the smoke test can spot this deploy
set -euo pipefail
incoming=${1:?debs dir}
out=${2:?output dir}
root=$(cd "$(dirname "$0")/.." && pwd)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/conf"
if [[ ${SKIP_SIGNING:-0} == 1 ]]; then
  grep -v '^SignWith:' "$root/conf/distributions" > "$work/conf/distributions"
else
  cp "$root/conf/distributions" "$work/conf/distributions"
fi

codenames=$(awk '/^Codename:/ {print $2}' "$root/conf/distributions")

shopt -s nullglob
for deb in "$incoming"/*.deb; do
  version=$(dpkg-deb -f "$deb" Version)
  target=""
  for c in $codenames; do
    [[ $version == *"$c" ]] && target=$c
  done
  if [[ -z $target ]]; then
    echo "::error::$(basename "$deb"): version $version doesn't end in a known codename ($codenames)"
    exit 1
  fi
  reprepro -b "$work" --export=never includedeb "$target" "$deb"
done
reprepro -b "$work" export

rm -rf "$out"
mkdir -p "$out"
cp -r "$work/dists" "$out/"
[[ -d $work/pool ]] && cp -r "$work/pool" "$out/"
cp "$root/repo.asc" "$out/"
cp -r "$root/rosdep" "$out/"
for c in $codenames; do
  reprepro -b "$work" list "$c" > "$out/packages-$c.txt"
done
echo "${BUILD_ID:-local}" > "$out/build-id.txt"
echo "Built repo in $out:"
cat "$out"/packages-*.txt
