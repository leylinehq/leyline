#!/bin/zsh
# Builds DXVK (DirectX 9/10/11 on Vulkan, which MoltenVK runs on Metal) for Leyline, from CodeWeavers'
# DXVK source: the macOS-capable 1.10 branch that CrossOver ships, published under DXVK's zlib license
# in CodeWeavers' CrossOver source release (crossover-sources-<version>.tar.gz, folder 'dxvk').
#
#   ./build-dxvk.sh <dxvk source folder> <output folder>
#
# Result: <output folder>/dxvk-<version>.tar.xz holding x86_64-windows/ and i386-windows/ with d3d9,
# d3d10, d3d10_1, d3d10core and d3d11 (the set CrossOver uses; Wine's own dxgi works with them),
# plus LICENSE and VERSION. Install it with: leyline components install dxvk <that file>
#
# Needs: meson and ninja, glslangValidator (Khronos glslang), the mingw-w64 cross compilers
# (x86_64-w64-mingw32-gcc, i686-w64-mingw32-gcc), and Wine's winebuild (set WINEBUILD=<path> if it
# isn't on PATH): Wine loads DLLs from Leyline's component folders only when they're marked builtin.
# DXVK 1.10 predates GCC 13, whose headers no longer pull in <cstdint> on their own (it's added on
# the command line), and mingw-w64 12, which declares two things DXVK does (patches/dxvk/0001).
set -euo pipefail
setopt null_glob extended_glob

die() { print -u2 -r -- "build-dxvk: $*"; exit 1 }
(( $# == 2 )) || die "usage: build-dxvk.sh <dxvk source folder> <output folder>"
SRC=${1:A}; OUT=${2:A}
[[ -f $SRC/meson.build && -f $SRC/build-win64.txt ]] || die "$SRC isn't a DXVK source folder."
for t in meson ninja glslangValidator x86_64-w64-mingw32-gcc i686-w64-mingw32-gcc; do
  command -v $t >/dev/null || die "$t isn't on PATH."
done
WB=${WINEBUILD:-$(command -v winebuild || true)}
[[ -x $WB ]] || die "Wine's winebuild isn't on PATH. Set WINEBUILD=<path to winebuild>."

VER=$(grep -m1 "^project('dxvk'" "$SRC/meson.build" | grep -oE "[ ,(]version *: *'[^']+'" | head -1 | sed -E "s/.*'([^']+)'/\1/")
[[ -n $VER ]] || die "Couldn't read DXVK's version from meson.build."
NAME=dxvk-$VER-macos
WORK=$(mktemp -d "${TMPDIR:-/tmp}/leyline-dxvk.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
STAGE=$WORK/$NAME
mkdir -p "$STAGE" "$OUT"

# Leyline's fixes (patches/dxvk) go onto a copy, so the source folder stays as it came.
PATCHES=${0:A:h:h}/patches/dxvk
cp -R "$SRC" "$WORK/src"; SRC=$WORK/src
for p in $PATCHES/*.patch; do
  patch -s -p1 -d "$SRC" <"$p" || die "${p:t} doesn't apply to this DXVK source."
done

build() {  # build <64|32> <wine arch folder>
  local bits=$1 arch=$2
  print -r -- "Building DXVK $VER, ${bits}-bit..."
  meson setup --cross-file "$SRC/build-win$bits.txt" --buildtype release --strip \
    --prefix "$WORK/inst$bits" --bindir bin --libdir lib \
    -Denable_tests=false -Denable_dxgi=false -Dcpp_args="['-include','cstdint']" \
    "$WORK/build$bits" "$SRC" >"$WORK/meson$bits.log" 2>&1 ||
    { tail -20 "$WORK/meson$bits.log" >&2; die "meson setup failed (${bits}-bit)." }
  ninja -C "$WORK/build$bits" install >"$WORK/ninja$bits.log" 2>&1 ||
    { tail -30 "$WORK/ninja$bits.log" >&2; die "The ${bits}-bit build failed." }
  mkdir -p "$STAGE/$arch"
  local d
  for d in d3d9 d3d10 d3d10_1 d3d10core d3d11; do
    [[ -f $WORK/inst$bits/bin/$d.dll ]] || die "The ${bits}-bit build made no $d.dll."
    cp "$WORK/inst$bits/bin/$d.dll" "$STAGE/$arch/"
    "$WB" --builtin "$STAGE/$arch/$d.dll" || die "winebuild couldn't mark $d.dll as builtin."
  done
}
build 64 x86_64-windows
build 32 i386-windows

cp "$SRC/LICENSE" "$STAGE/LICENSE"
print -r -- "$VER-macos (CodeWeavers' DXVK source, built by Leyline)" >"$STAGE/VERSION"
[[ -f $SRC/dxvk.conf ]] && cp "$SRC/dxvk.conf" "$STAGE/dxvk.conf.example"
tar -C "$WORK" -cJf "$OUT/$NAME.tar.xz" "$NAME"
shasum -a 256 "$OUT/$NAME.tar.xz" | awk '{print $1}' >"$OUT/$NAME.tar.xz.sha256"
print -r -- "Built $OUT/$NAME.tar.xz"
