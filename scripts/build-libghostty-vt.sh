#!/bin/sh
# Build libghostty-vt, Ghostty's terminal library, from its own source
# release into third_party/libghostty-vt, where the app's build links it in
# statically. Needs zig 0.17 or newer. Downloads are checked against the
# pinned hashes, and the build runs offline from the bundled dependencies.
# Fixes in scripts/patches/libghostty-vt-<version>-*.patch go on top of the
# release before it's built.
#
#   scripts/build-libghostty-vt.sh [PREFIX]
#
# Set LIBGHOSTTY_VT_SOURCES to a directory that already holds the two
# tarballs to skip the download (the PKGBUILD does).
set -eu

version=1.0.2
src_sha256=1dcafa8a3357f3a6bbf4f2696e61de611400c5469518716793dfffd35f008b3e
deps_sha256=c56156dbea82fdf71f13bf0d704cdf4393b6a04208d7f9691e0d7f60c7f9ca4d

zig=$(zig version 2>/dev/null || echo none)
case "$zig" in
  0.1[7-9]* | 0.[2-9][0-9]* | [1-9]*) ;;
  *) echo "libghostty-vt $version needs zig 0.17 or newer (found $zig)" >&2; exit 1 ;;
esac

# The physical path: Zig can't find its generated files through a symlink.
root=$(cd "$(dirname "$0")/.." && pwd -P)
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
for p in "$root/scripts/patches/libghostty-vt-$version-"*.patch; do
  [ -f "$p" ] || continue
  patch -p1 --batch --forward --fuzz=0 --no-backup-if-mismatch --quiet <"$p" \
    || { echo "couldn't apply $p to libghostty-vt $version" >&2; exit 1; }
done
# Start the default prefix clean; a prefix you name is left as it is.
[ $# -eq 0 ] && rm -rf "$prefix"
zig build \
  --summary none \
  --prefix "$prefix" \
  --system "$work/deps/libghostty-vt-$version-deps" \
  -Doptimize=ReleaseFast \
  -Dcpu=baseline \
  -Dversion-string="$version"

# Linking it in statically ships its code, and the code it links, so keep
# every license alongside: the ones the release's own third-party manifest
# (deps/libghostty-vt-third-party.json) marks as linked.
licenses="$prefix/share/licenses/libghostty-vt"
d="$work/deps/libghostty-vt-$version-deps"
mkdir -p "$licenses"
cp LICENSE "$licenses/LICENSE"
for pair in \
  "highway:$d/N-V-__8AAGmZhABbsPJLfbqrh6JTHsXhY6qCaLAQyx25e0XE" \
  "simdutf:pkg/simdutf/vendor" \
  "translate_c:$d/translate_c-2.0.0-Q_BUWltOBwBYABF84EUL208pIFeUIwbBs29FmVBaafN5" \
  "uucode:$d/uucode-0.2.0-ZZjBPm6FVgBcY-79AHV8ckQj86z0JwOyVyj89VeZrEiv" \
  "wuffs:$d/N-V-__8AAP5JWgCGP_AD0teWpa4krRvE9VPZzvviGdbmN4jI"; do
  name=${pair%%:*}
  dir=${pair#*:}
  mkdir -p "$licenses/$name"
  found=0
  for f in "$dir"/LICENSE*; do
    [ -f "$f" ] && cp "$f" "$licenses/$name/" && found=1
  done
  [ "$found" = 1 ] || { echo "no license found for $name in $dir" >&2; exit 1; }
done

# uucode's license refers to notices its archive leaves out; they're kept
# in LICENSES/uucode.
cp "$root/LICENSES/uucode/LICENSE_unicode" "$root/LICENSES/uucode/LICENSE_Bjoern_Hoehrmann" "$licenses/uucode/"

echo "libghostty-vt $version is in $prefix"
