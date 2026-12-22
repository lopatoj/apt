#!/usr/bin/env bash
# Download the .deb assets of every release listed in packages.yaml.
# Usage: fetch-debs.sh <packages.yaml> <dest-dir>   (needs gh + yq; GH_TOKEN set)
set -euo pipefail
list=${1:?packages.yaml}
dest=${2:?dest dir}
mkdir -p "$dest"

count=$(yq '.packages | length' "$list")
for ((i = 0; i < count; i++)); do
  repo=$(yq ".packages[$i].repo" "$list")
  tag=$(yq ".packages[$i].tag" "$list")
  echo "Fetching $repo@$tag"
  gh release download "$tag" --repo "$repo" --pattern '*.deb' --dir "$dest" --clobber
done
ls -l "$dest"
