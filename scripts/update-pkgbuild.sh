#!/usr/bin/env bash
# Update pkgver (and reset pkgrel), refresh checksums and regenerate .SRCINFO.
# Must run as a non-root user (updpkgsums/makepkg refuse root).
set -euo pipefail

version="${1:?usage: update-pkgbuild.sh <pkgver> [pkgdir]}"
pkgdir="${2:-pkgbuild/workbuddy2api-panel}"

cd "$pkgdir"

cur_ver=$(sed -n 's/^pkgver=//p' PKGBUILD)
if [ "$version" != "$cur_ver" ]; then
  echo "updating pkgver: ${cur_ver} -> ${version}"
  sed -i "s/^pkgver=.*/pkgver=${version}/" PKGBUILD
  sed -i "s/^pkgrel=.*/pkgrel=1/" PKGBUILD
else
  echo "pkgver already ${version}"
fi

updpkgsums
makepkg --printsrcinfo > .SRCINFO
echo "PKGBUILD and .SRCINFO updated"
