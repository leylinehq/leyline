#!/bin/zsh
# Builds the x86_64 libraries a Leyline runtime loads, from their official releases, so a runtime package
# doesn't depend on anything installed on the Mac (see package-runtime.sh).
#
#   ./build-runtime-libs.sh <work folder>
#
# Result: <work folder>/lib holds libMoltenVK, libfreetype.6, libgnutls.30 (with Nettle, Hogweed and GMP)
# and libSDL2-2.0.0, plus lib/licenses with each one's license. Pass <work folder>/lib to package-runtime.sh.
#
# Every download is pinned to a version and SHA-256 below. Sources are also signed by their maintainers;
# those signatures were checked when these versions were picked.
#   MoltenVK  Apache-2.0      Khronos's prebuilt release (universal; the x86_64 half is kept)
#   SDL2      zlib            SDL's prebuilt release (universal; the x86_64 half is kept)
#   FreeType  FTL or GPLv2    built here
#   GnuTLS    LGPLv2.1+       built here, with Nettle and GMP (LGPLv3+ or GPLv2+) and libtasn1 (LGPLv2.1+)
set -euo pipefail
setopt null_glob extended_glob

die() { print -u2 -r -- "build-runtime-libs: $*"; exit 1 }
(( $# == 1 )) || die "usage: build-runtime-libs.sh <work folder>"
W=${1:A}; DL=$W/downloads; SRC=$W/src; P=$W/prefix; OUT=$W/lib
mkdir -p "$DL" "$SRC" "$P" "$OUT/licenses"

PINS=(
  https://github.com/KhronosGroup/MoltenVK/releases/download/v1.4.2/MoltenVK-macos.tar
    f95765a6229cb7b915990a2890ce12ebe36a730b021545d3d52ae69ce4c4024e
  https://github.com/libsdl-org/SDL/releases/download/release-2.32.10/SDL2-2.32.10.dmg
    4a7ac31640d70214e848f994be8a12849c0f97918a7e6c2e27a40036166d1a7f
  https://download.savannah.gnu.org/releases/freetype/freetype-2.15.0.tar.xz
    93cd47eb719c325107f2d3cf087d06299e944c3b48a40b55537302304dea1dd5
  https://gmplib.org/download/gmp/gmp-6.3.0.tar.xz
    a3c2b80201b89e68616f4ad30bc66aee4927c3ce50e33929ca819d5c43538898
  https://ftp.gnu.org/gnu/nettle/nettle-3.10.2.tar.gz
    fe9ff51cb1f2abb5e65a6b8c10a92da0ab5ab6eaf26e7fc2b675c45f1fb519b5
  https://ftp.gnu.org/gnu/libtasn1/libtasn1-4.21.0.tar.gz
    1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87
  https://www.gnupg.org/ftp/gcrypt/gnutls/v3.8/gnutls-3.8.14.tar.xz
    7e2d258071f5db9620aa7ff34259331d004f7beafa3eb18560cfaf60acfbf02a
)

print -r -- "Fetching..."
local i url sum f
for (( i = 1; i <= ${#PINS}; i += 2 )); do
  url=${PINS[i]}; sum=${PINS[i+1]}; f=$DL/${url:t}
  if [[ ! -f $f || $(shasum -a 256 "$f" | awk '{print $1}') != $sum ]]; then
    curl -fsSL --proto '=https' --max-time 900 -o "$f.part" "$url" || die "Couldn't download $url"
    mv -f "$f.part" "$f"
  fi
  [[ $(shasum -a 256 "$f" | awk '{print $1}') == $sum ]] || die "${f:t} doesn't match its pinned SHA-256."
done

export MACOSX_DEPLOYMENT_TARGET=11.0
export CC="clang -arch x86_64" CXX="clang++ -arch x86_64" CFLAGS="-O2" CPPFLAGS="-I$P/include" LDFLAGS="-L$P/lib"
export PKG_CONFIG_LIBDIR=$P/lib/pkgconfig PKG_CONFIG_PATH=   # never this Mac's own (arm64) libraries
HOST=x86_64-apple-darwin BUILD=aarch64-apple-darwin J=$(sysctl -n hw.ncpu)

unpack() {  # unpack <file>: into its own folder under src; prints the source folder
  local d=$SRC/${${1:t}%.tar.*}
  rm -rf "$d"; tar -xf "$1" -C "$SRC"; print -r -- "$d"
}
autobuild() {  # autobuild <name> <source folder> <configure args...>
  local name=$1 d=$2; shift 2
  print -r -- "Building $name..."
  ( cd "$d" && ./configure --prefix="$P" --host=$HOST --build=$BUILD --enable-shared --disable-static "$@" >"$W/$name-configure.log" 2>&1 &&
    make -j$J >"$W/$name-make.log" 2>&1 && make install >"$W/$name-install.log" 2>&1 ) ||
    die "$name failed: see $W/$name-*.log"
  local -a lic; lic=( $d/COPYING*(N.) $d/LICENSE*(N.) $d/docs/LICENSE.TXT(N) $d/docs/FTL.TXT(N) $d/docs/GPLv2.TXT(N) )
  mkdir -p "$OUT/licenses/$name"; (( ${#lic} )) && cp $lic "$OUT/licenses/$name/"
  return 0
}

d=$(unpack "$DL/gmp-6.3.0.tar.xz");      autobuild gmp "$d" --enable-fat
d=$(unpack "$DL/nettle-3.10.2.tar.gz");  autobuild nettle "$d" --enable-fat --disable-documentation --disable-openssl
d=$(unpack "$DL/libtasn1-4.21.0.tar.gz"); autobuild libtasn1 "$d" --disable-doc
d=$(unpack "$DL/gnutls-3.8.14.tar.xz");  autobuild gnutls "$d" \
  --with-included-unistring --without-p11-kit --without-idn --without-brotli --without-zstd \
  --without-tpm --without-tpm2 --disable-doc --disable-tests --disable-tools --disable-cxx --disable-guile --disable-nls \
  --disable-libdane --with-default-trust-store-file= --with-default-trust-store-dir= \
  --with-system-priority-file=/etc/gnutls/config   # root-owned, not the build folder
d=$(unpack "$DL/freetype-2.15.0.tar.xz"); autobuild freetype "$d" --without-png --without-brotli --without-bzip2 --without-harfbuzz \
  ac_cv_header_hvf_Scaler_h=no   # Apple's HVF scaler exists only on macOS 15.4+, and Wine doesn't use it

print -r -- "Taking MoltenVK and SDL2..."
local mvk=$SRC/MoltenVK
rm -rf "$mvk"; mkdir -p "$mvk"; tar -xf "$DL/MoltenVK-macos.tar" -C "$mvk"
f=( $mvk/**/dynamic/dylib/macOS/libMoltenVK.dylib(.) ); (( ${#f} )) || die "No libMoltenVK.dylib in the MoltenVK release."
lipo "${f[1]}" -thin x86_64 -output "$OUT/libMoltenVK.dylib" 2>/dev/null || cp "${f[1]}" "$OUT/libMoltenVK.dylib"
lic=( $mvk/**/LICENSE(N.) ); mkdir -p "$OUT/licenses/MoltenVK"; (( ${#lic} )) && cp "${lic[1]}" "$OUT/licenses/MoltenVK/"
local mnt=$W/sdl-mount; mkdir -p "$mnt"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mnt" "$DL/SDL2-2.32.10.dmg"
{
  lipo "$mnt/SDL2.framework/Versions/A/SDL2" -thin x86_64 -output "$OUT/libSDL2-2.0.0.dylib" 2>/dev/null ||
    cp "$mnt/SDL2.framework/Versions/A/SDL2" "$OUT/libSDL2-2.0.0.dylib"
  mkdir -p "$OUT/licenses/SDL2"; cp "$mnt/License.txt" "$OUT/licenses/SDL2/"
} always { hdiutil detach -quiet "$mnt" || true }
chmod u+w "$OUT"/*.dylib
install_name_tool -id @rpath/libSDL2-2.0.0.dylib "$OUT/libSDL2-2.0.0.dylib"
install_name_tool -id @rpath/libMoltenVK.dylib "$OUT/libMoltenVK.dylib"

for f in $P/lib/lib(gmp|nettle|hogweed|tasn1|gnutls|freetype)*.dylib; do cp -P "$f" "$OUT/"; done
print -r -- "Done: $OUT"
ls "$OUT"
for f in $OUT/*.dylib(.); do printf "  %-28s %s\n" "${f:t}" "$(lipo -archs "$f")"; done
