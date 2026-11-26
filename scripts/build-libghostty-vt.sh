#!/bin/sh
# Build libghostty-vt, Ghostty's terminal library, from its own source
# release into third_party/libghostty-vt, where the app's build links it in
# statically. Needs zig 0.17 or newer. Downloads are checked against the
# pinned hashes, and the build runs offline from the bundled dependencies.
#
#   scripts/build-libghostty-vt.sh [PREFIX]
#
# Set LIBGHOSTTY_VT_SOURCES to a directory that already holds the two
# tarballs to skip the download (the PKGBUILD does).
set -eu

version=1.0.2
src_sha256=1dcafa8a3357f3a6bbf4f2696e61de611400c5469518716793dfffd35f008b3e
deps_sha256=c56156dbea82fdf71f13bf0d704cdf4393b6a04208d7f9691e0d7f60c7f9ca4d

root=$(cd "$(dirname "$0")/.." && pwd)
prefix=${1:-$root/third_party/libghostty-vt}
work=$root/third_party/build
src=libghostty-vt-$version.tar.gz
deps=libghostty-vt-$version-deps.tar.gz

mkdir -p "$work"
cd "$work"
for f in "$src" "$deps"; do
  if [ -n "${LIBGHOSTTY_VT_SOURCES:-}" ] && [ -f "$LIBGHOSTTY_VT_SOURCES/$f" ]; then
    cp "$LIBGHOSTTY_VT_SOURCES/$f" "$f"
  elif [ ! -f "$f" ]; then
    curl -fL --proto '=https' -o "$f.part" "https://release.files.ghostty.org/libghostty-vt/$version/$f"
    mv "$f.part" "$f"
  fi
done
printf '%s  %s\n%s  %s\n' "$src_sha256" "$src" "$deps_sha256" "$deps" | sha256sum -c -

rm -rf src deps
mkdir src deps
tar -xzf "$src" -C src
tar -xzf "$deps" -C deps

cd "src/libghostty-vt-$version"
# Start the default prefix clean; a prefix you name is left as it is.
[ $# -eq 0 ] && rm -rf "$prefix"
zig build \
  --summary none \
  --prefix "$prefix" \
  --system "$work/deps/libghostty-vt-$version-deps" \
  -Doptimize=ReleaseFast \
  -Dcpu=baseline \
  -Dversion-string="$version"

echo "libghostty-vt $version is in $prefix"
