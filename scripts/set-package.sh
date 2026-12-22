#!/usr/bin/env bash
# Add or update a package entry in packages.yaml.
# Usage: set-package.sh <owner/repo> <tag> [packages.yaml] [allowed-owner]
set -euo pipefail
repo=${1:?owner/repo}
tag=${2:?tag}
file=${3:-packages.yaml}
owner=${4:-}

[[ $repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "::error::bad repo '$repo'"; exit 1; }
[[ $tag =~ ^[A-Za-z0-9_.+-]+$ ]] || { echo "::error::bad tag '$tag'"; exit 1; }
if [[ -n $owner && ${repo%%/*} != "$owner" ]]; then
  echo "::error::$repo is not owned by $owner"; exit 1
fi

export REPO=$repo TAG=$tag
if [[ $(yq '[.packages[] | select(.repo == strenv(REPO))] | length' "$file") -gt 0 ]]; then
  yq -i '(.packages[] | select(.repo == strenv(REPO))).tag = strenv(TAG)' "$file"
else
  yq -i '.packages += [{"repo": strenv(REPO), "tag": strenv(TAG)}]' "$file"
fi
