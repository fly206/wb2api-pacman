#!/usr/bin/env bash
# Create a pacman database repository from built packages.
# Usage: make-repo.sh [pkgdir] [outdir]
set -euo pipefail

pkgdir="${1:-pkgbuild/workbuddy2api-panel}"
outdir="${2:-out/x86_64}"
repo_name="${REPO_NAME:-wb2api}"

mkdir -p "$outdir"

# Copy built packages (skip debug packages and any leftovers from earlier builds).
find "$pkgdir" -maxdepth 1 -type f -name '*.pkg.tar.zst' ! -name '*-debug-*' \
  -exec cp -f {} "$outdir/" \;

if ! ls "$outdir"/*.pkg.tar.zst >/dev/null 2>&1; then
  echo "no packages found in $pkgdir" >&2
  exit 1
fi

cd "$outdir"

rm -f "${repo_name}.db" "${repo_name}.db.tar.gz" "${repo_name}.files" "${repo_name}.files.tar.gz"
repo-add --nocolor "${repo_name}.db.tar.gz" ./*.pkg.tar.zst

# GitHub Pages does not support symlinks: replace the .db/.files symlinks
# created by repo-add with real files.
rm -f "${repo_name}.db" "${repo_name}.files"
cp "${repo_name}.db.tar.gz" "${repo_name}.db"
cp "${repo_name}.files.tar.gz" "${repo_name}.files"

echo "repository contents:"
ls -l
