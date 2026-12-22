#!/usr/bin/env bash
# Install every published package for this container's Ubuntu release
# straight from the live repo. Run as root in a ros:<distro> container.
set -euo pipefail
REPO_URL=${REPO_URL:-https://apt.lopa.to}
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq curl ca-certificates >/dev/null
codename=$(. /etc/os-release && echo "$VERSION_CODENAME")
arch=$(dpkg --print-architecture)

# GitHub Pages caches for up to ~10 min; wait until this run's build is live.
if [[ -n ${BUILD_ID:-} ]]; then
  live=""
  for i in $(seq 1 60); do
    live=$(curl -fsSL "$REPO_URL/build-id.txt" 2>/dev/null || true)
    [[ $live == "$BUILD_ID" ]] && break
    echo "Waiting for deploy $BUILD_ID (live: ${live:-none}, try $i)"
    sleep 15
  done
  [[ $live == "$BUILD_ID" ]] || { echo "::error::site never served build $BUILD_ID"; exit 1; }
fi

curl -fsSL "$REPO_URL/repo.asc" -o /usr/share/keyrings/lopato-apt.asc
echo "deb [signed-by=/usr/share/keyrings/lopato-apt.asc] $REPO_URL $codename main" \
  > /etc/apt/sources.list.d/lopato-apt.list

apt-get update 2>&1 | tee /tmp/apt-update.log
if grep -E '^(W|E):' /tmp/apt-update.log | grep -q "${REPO_URL#https://}"; then
  echo "::error::apt reported a problem with $REPO_URL"; exit 1
fi

pkgs=$(curl -fsSL "$REPO_URL/packages-$codename.txt" | grep "|$arch:" | awk '{print $2}' | sort -u || true)
if [[ -z $pkgs ]]; then
  echo "No $arch packages published for $codename; nothing to install."
  exit 0
fi
echo "Installing: $pkgs"
apt-get install -y $pkgs
