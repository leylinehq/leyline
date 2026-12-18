#!/bin/zsh
# Builds video playback for Leyline: GStreamer and the libraries it needs, from their official releases,
# and Wine's winegstreamer against them. The result is a component any Leyline runtime of the same Wine
# version can use (Leyline links it in when a game has 'video on').
#
#   ./build-gstreamer.sh <wine source> <wine build folder> <output folder>
#
# <wine source>        the Wine source the runtime was built from (with Leyline's patches)
# <wine build folder>  that runtime's build folder: its tools (winebuild, widl...) are reused, so only
#                      winegstreamer is compiled here, in a folder of its own
# Result: <output folder>/gstreamer-<version>.tar.xz. Install it with:
#   leyline components install gstreamer <that file>
#
# The plugins are the set CrossOver ships: containers (MP4/MOV, AVI, ASF/WMV, WAV), parsers, conversion,
# and Apple's own decoders, so nothing patent-encumbered is compiled in: VideoToolbox (H.264, HEVC,
# ProRes) through applemedia, and AudioToolbox (AAC, MP3) through osxaudio's atdec.
#
# Every download is pinned to a version and SHA-256 (from each project's published checksums).
#   libffi  MIT       PCRE2  BSD-3-Clause      GLib  LGPL-2.1+ (with proxy-libintl, LGPL-2.1+)
#   GStreamer core and plugins-base/good/bad/ugly  LGPL-2.1+ (only LGPL plugins are built)
# Needs: meson and ninja, Xcode's command-line tools, Rosetta, mingw-w64 (for winegstreamer's PE half).
set -euo pipefail
setopt null_glob extended_glob

die() { print -u2 -r -- "build-gstreamer: $*"; exit 1 }
(( $# == 3 )) || die "usage: build-gstreamer.sh <wine source> <wine build folder> <output folder>"
WSRC=${1:A}; WBUILD=${2:A}; OUT=${3:A}
[[ -x $WSRC/configure && -d $WSRC/dlls/winegstreamer ]] || die "$WSRC isn't a Wine source folder."
[[ -x $WBUILD/tools/winebuild/winebuild ]] || die "$WBUILD isn't a built Wine (no tools/winebuild/winebuild)."
# GStreamer's parser needs bison 2.4 or later; macOS has 2.3. Homebrew's (brew install bison) is used.
for b in /opt/homebrew/opt/bison/bin /usr/local/opt/bison/bin; do [[ -x $b/bison ]] && { PATH=$b:$PATH; break }; done
for t in meson ninja bison x86_64-w64-mingw32-gcc; do command -v $t >/dev/null || die "$t isn't on PATH."; done
[[ $(bison --version | awk 'NR==1 {print $NF}') != 2.* || $(bison --version | awk 'NR==1 {print $NF}') == 2.([4-9]|[1-9][0-9])* ]] ||
  die "bison 2.4 or later is needed (macOS has 2.3): brew install bison" 

GST=1.28.10
PINS=(
  https://github.com/libffi/libffi/releases/download/v3.8.3/libffi-3.8.3.tar.gz
    ec4eced49619165c5a18a66b00a0a501250e74eb1b0e7b6547c8beabf95a98e2
  https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.50/pcre2-10.50.tar.bz2
    7fab184d17d8f24f52deb4eb3782af7484541913cbc75295c5d292b1cf9e1a1d
  https://download.gnome.org/sources/glib/2.90/glib-2.90.3.tar.xz
    03210c169b2e5f122fd7e12070c7423f4fbf9139cecdeb9c6a11ef4d46773574
  https://gstreamer.freedesktop.org/src/gstreamer/gstreamer-$GST.tar.xz
    041320e1889a998af84084546dbc4028d977727c4b9e247e67b6716dc0e597f8
  https://gstreamer.freedesktop.org/src/gst-plugins-base/gst-plugins-base-$GST.tar.xz
    b8794b37bf24ab961444a32e4584d80718ef46f6172b5894a1cff472703520ab
  https://gstreamer.freedesktop.org/src/gst-plugins-good/gst-plugins-good-$GST.tar.xz
    1d5b4eadb355abebc73007431040802697331f50800b301369dcdbe1435ecd80
  https://gstreamer.freedesktop.org/src/gst-plugins-bad/gst-plugins-bad-$GST.tar.xz
    d1f977b31a955f2e4056bf76e4140aedb6514dd4ac6cf827677053b6778b37ae
  https://gstreamer.freedesktop.org/src/gst-plugins-ugly/gst-plugins-ugly-$GST.tar.xz
    4805392d6f87d745642ffab4ff65cfbb8fb2b99f973400e3ecea4efb3642f3b0
)

W=${LEYLINE_GST_WORK:-$(mktemp -d "${TMPDIR:-/tmp}/leyline-gst.XXXXXX")}
DL=$W/downloads; SRC=$W/src; P=$W/prefix
mkdir -p "$DL" "$SRC" "$P" "$OUT"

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
export PKG_CONFIG_LIBDIR=$P/lib/pkgconfig PKG_CONFIG_PATH=   # never this Mac's own (arm64) libraries
J=$(sysctl -n hw.ncpu)
CROSS=$W/x86_64-darwin.ini
cat >"$CROSS" <<EOF
[binaries]
c = ['clang', '-arch', 'x86_64']
cpp = ['clang++', '-arch', 'x86_64']
objc = ['clang', '-arch', 'x86_64']
objcpp = ['clang++', '-arch', 'x86_64']
ar = 'ar'
strip = 'strip'
pkg-config = 'pkg-config'

[properties]
needs_exe_wrapper = false

[built-in options]
c_args = ['-O2']
c_link_args = ['-L$P/lib']

[host_machine]
system = 'darwin'
subsystem = 'macos'
kernel = 'xnu'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'
EOF

unpack() {  # unpack <file>: into its own folder under src; prints the source folder
  local d=$SRC/${${1:t}%.tar.*}
  rm -rf "$d"; tar -xf "$1" -C "$SRC"; print -r -- "$d"
}
done_mark() { print -r -- "$P/.built-${${1:t}%.tar.*}" }   # a step that finished, for re-runs
autobuild() {  # autobuild <tarball> <configure args...>
  [[ -f $(done_mark "$1") ]] && return 0
  local mark; mark=$(done_mark "$1")
  local d; d=$(unpack "$1"); shift
  print -r -- "Building ${d:t}..."
  ( cd "$d" && CC="clang -arch x86_64" CFLAGS="-O2" ./configure --host=x86_64-apple-darwin --prefix="$P" \
      --disable-static "$@" >build.log 2>&1 && make -j$J >>build.log 2>&1 && make install >>build.log 2>&1 ) ||
    { tail -30 "$d/build.log" >&2; die "${d:t} failed to build." }
  rm -rf "$d"; touch "$mark"
}
mesonbuild() {  # mesonbuild <tarball> <meson options...>
  [[ -f $(done_mark "$1") ]] && return 0
  local mark; mark=$(done_mark "$1")
  local d; d=$(unpack "$1"); shift
  print -r -- "Building ${d:t}..."
  meson setup --cross-file "$CROSS" --prefix "$P" --libdir lib --buildtype release --wrap-mode=default \
    "$@" "$d/build" "$d" >"$d/meson.log" 2>&1 || { tail -40 "$d/meson.log" >&2; die "${d:t}: meson setup failed." }
  ninja -C "$d/build" install >"$d/ninja.log" 2>&1 || { grep -E "error|FAILED" "$d/ninja.log" | head -20 >&2; die "${d:t} failed to build." }
  rm -rf "$d"; touch "$mark"
}

autobuild "$DL/libffi-3.8.3.tar.gz" --disable-docs --disable-multi-os-directory
autobuild "$DL/pcre2-10.50.tar.bz2" --enable-pcre2-8 --disable-pcre2-16 --disable-pcre2-32 --enable-jit
# GLib takes libintl from its own proxy-libintl subproject (pinned by GLib's wrap file).
mesonbuild "$DL/glib-2.90.3.tar.xz" -Dtests=false -Dintrospection=disabled -Dnls=disabled \
  -Dman-pages=disabled -Ddocumentation=false -Dsysprof=disabled -Dlibelf=disabled -Dselinux=disabled \
  -Dxattr=false -Dlibmount=disabled -Dforce_fallback_for=proxy-libintl
GSTCOMMON=(-Dauto_features=disabled -Dexamples=disabled -Dtests=disabled -Dnls=disabled -Ddoc=disabled)
mesonbuild "$DL/gstreamer-$GST.tar.xz" $GSTCOMMON -Dtools=disabled -Dintrospection=disabled \
  -Dgst_debug=true -Dcheck=disabled -Dcoretracers=disabled -Dbenchmarks=disabled -Dptp-helper=disabled
mesonbuild "$DL/gst-plugins-base-$GST.tar.xz" $GSTCOMMON -Dtools=disabled -Dintrospection=disabled \
  -Dapp=enabled -Daudioconvert=enabled -Daudioresample=enabled -Dplayback=enabled -Dtypefind=enabled \
  -Dvideoconvertscale=enabled -Dpbtypes=enabled -Dgl=enabled -Dgl_api=opengl -Dgl_platform=cgl -Dgl_winsys=cocoa
mesonbuild "$DL/gst-plugins-good-$GST.tar.xz" $GSTCOMMON \
  -Disomp4=enabled -Daudioparsers=enabled -Davi=enabled -Ddeinterlace=enabled -Did3demux=enabled \
  -Dwavparse=enabled -Dvideofilter=enabled -Dosxaudio=enabled   # osxaudio holds atdec, AudioToolbox's AAC/MP3 decoder
mesonbuild "$DL/gst-plugins-bad-$GST.tar.xz" $GSTCOMMON -Dtools=disabled -Dintrospection=disabled \
  -Dgpl=disabled -Dapplemedia=enabled -Dvideoparsers=enabled -Dgl=enabled
mesonbuild "$DL/gst-plugins-ugly-$GST.tar.xz" ${GSTCOMMON:#-Dexamples=disabled} -Dgpl=disabled -Dasfdemux=enabled

# winegstreamer, in a build folder of its own that borrows the runtime build's tools.
print -r -- "Building winegstreamer..."
WB=$W/wine-gst; mkdir -p "$WB"
(
  cd "$WB"
  export MACOSX_DEPLOYMENT_TARGET=14.0 CC="clang -arch x86_64" CXX="clang++ -arch x86_64"
  export CFLAGS="-O2 -g0" CROSSCFLAGS="-O2 -g0" ac_cv_func_pipe2=no
  export PKG_CONFIG_LIBDIR=$P/lib/pkgconfig LDFLAGS="-L$P/lib"
  arch -x86_64 "$WSRC/configure" --enable-archs=i386,x86_64 --with-mingw --with-wine-tools="$WBUILD" \
    --without-x --without-wayland --without-oss --without-alsa --without-pulse --with-coreaudio \
    --without-freetype --without-gnutls --without-sdl --without-cups --without-vulkan --without-usb \
    --with-gstreamer --without-krb5 --without-netapi --without-gssapi --disable-tests --disable-winebth_sys \
    >configure.log 2>&1 || { tail -20 configure.log >&2; exit 1 }
  grep -q "winegstreamer" Makefile || { print -u2 "configure didn't find GStreamer"; exit 1 }
  arch -x86_64 make -j$J dlls/winegstreamer/winegstreamer.so dlls/winegstreamer/x86_64-windows/winegstreamer.dll \
    dlls/winegstreamer/i386-windows/winegstreamer.dll >make.log 2>&1 || { grep -E "error" make.log | head -20 >&2; exit 1 }
) || die "winegstreamer failed to build (see $WB)."

# Assemble: lib/wine/<arch>/winegstreamer.*, lib64/ (the libraries), lib64/gstreamer-1.0 (the plugins).
NAME=gstreamer-$GST
STAGE=$W/$NAME; rm -rf "$STAGE"
mkdir -p "$STAGE/lib/wine/x86_64-unix" "$STAGE/lib/wine/x86_64-windows" "$STAGE/lib/wine/i386-windows" \
  "$STAGE/lib64/gstreamer-1.0" "$STAGE/licenses"
cp "$WB/dlls/winegstreamer/winegstreamer.so" "$STAGE/lib/wine/x86_64-unix/"
cp "$WB/dlls/winegstreamer/x86_64-windows/winegstreamer.dll" "$STAGE/lib/wine/x86_64-windows/"
cp "$WB/dlls/winegstreamer/i386-windows/winegstreamer.dll" "$STAGE/lib/wine/i386-windows/"
local lib
for lib in $P/lib/*.dylib(.); do cp "$lib" "$STAGE/lib64/"; done
for lib in $P/lib/*.dylib(@); do cp -P "$lib" "$STAGE/lib64/"; done
for lib in $P/lib/gstreamer-1.0/*.dylib; do cp "$lib" "$STAGE/lib64/gstreamer-1.0/"; done

# Make everything find its libraries inside the package: ids and references become @rpath/<name>.
fix() {  # fix <file> <rpath...>
  local f=$1; shift
  local id dep r
  [[ $f == *.dylib && ! -L $f ]] && install_name_tool -id "@rpath/${f:t}" "$f" 2>/dev/null
  for dep in ${(f)"$(otool -L "$f" | tail -n +2 | awk '{print $1}')"}; do
    [[ $dep == $P/* ]] && install_name_tool -change "$dep" "@rpath/${dep:t}" "$f" 2>/dev/null
  done
  # Search paths the build left behind (its prefix) go, or they'd load the build's copies first.
  for r in ${(f)"$(otool -l "$f" | awk '/LC_RPATH/ { getline; getline; print $2 }')"}; do
    [[ $r == $W/* || $r == ${W:A}/* ]] && install_name_tool -delete_rpath "$r" "$f" 2>/dev/null
  done
  for r in "$@"; do install_name_tool -add_rpath "$r" "$f" 2>/dev/null || true; done
  codesign -f -s - "$f" >/dev/null 2>&1
}
for lib in $STAGE/lib64/*.dylib(.); do fix "$lib" @loader_path; done
for lib in $STAGE/lib64/gstreamer-1.0/*.dylib; do fix "$lib" @loader_path/..; done
fix "$STAGE/lib/wine/x86_64-unix/winegstreamer.so" @loader_path/../../../lib64
# Nothing may still point into the build folder.
for lib in $STAGE/lib64/**/*.dylib(.) $STAGE/lib/wine/x86_64-unix/winegstreamer.so; do
  { otool -L "$lib"; otool -l "$lib"; } | grep -qE "${W:A}|$W" && die "${lib:t} still refers to the build folder."
done

for f in $DL/*; do print -r -- "${f:t}"; done >"$STAGE/licenses/SOURCES"
# Each library's license, straight from its release tarball.
for f in $DL/*.tar.*; do
  typeset -a lic; lic=(${(f)"$(tar -tf "$f" 2>/dev/null | grep -E '^[^/]+/(COPYING|LICENSE|LICENCE)[^/]*$')"})
  (( ${#lic} )) && tar -xf "$f" -C "$STAGE/licenses" $lic 2>/dev/null
done
cp -f "$WSRC/COPYING.LIB" "$STAGE/licenses/wine-COPYING.LIB" 2>/dev/null || true
print -r -- "$GST (GStreamer $GST, GLib 2.90.3, built by Leyline)" >"$STAGE/VERSION"
tar -C "$W" -cJf "$OUT/$NAME.tar.xz" "$NAME"
shasum -a 256 "$OUT/$NAME.tar.xz" | awk '{print $1}' >"$OUT/$NAME.tar.xz.sha256"
[[ -n ${LEYLINE_GST_WORK:-} ]] || rm -rf "$W"
print -r -- "Built $OUT/$NAME.tar.xz"
