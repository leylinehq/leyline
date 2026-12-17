#!/bin/zsh
# Packages a built Wine runtime as one relocatable download: leyline-runtime-x86_64.tar.xz
# plus a .sha256 beside it. Install one with: leyline runtime install <file or URL>
#
#   ./package-runtime.sh <runtime folder> <libraries folder> <output folder> [--local-test]
#
# <runtime folder>    Wine installed with 'make install' (bin/wine, lib/wine, share/wine)
# <libraries folder>  the x86_64 libraries Wine loads: MoltenVK, FreeType, GnuTLS (and GMP, Nettle...),
#                     SDL2, libffi. Symlinks are followed and every file is copied in.
# --local-test        allow libraries that come from CrossOver. The result is for trying the package on
#                     this Mac only: CrossOver's files are not ours to publish, so it's named *-local-test.
#
# What it does: copies the runtime and the libraries into one folder, points every program's library
# search path (LC_RPATH) at the package's own lib folder instead of the folders it was built with,
# replaces the build machine's home-folder path in every file with a neutral one of the same length,
# re-signs what changed, checks the result runs from another place, and compresses it.
set -euo pipefail
setopt null_glob extended_glob

die() { print -u2 -r -- "package-runtime: $*"; exit 1 }
(( $# >= 3 )) || die "usage: package-runtime.sh <runtime folder> <libraries folder> <output folder> [--local-test]"
RT=${1:A}; DEPS=${2:A}; OUT=${3:A}; LOCAL=0
[[ ${4:-} == --local-test ]] && LOCAL=1
[[ -x $RT/bin/wine && -d $RT/lib/wine/x86_64-unix ]] || die "$RT isn't an installed Wine (no bin/wine or lib/wine/x86_64-unix)."
[[ -d $DEPS ]] || die "$DEPS isn't a folder."
mkdir -p "$OUT"

VERSION=$("$RT/bin/wine" --version 2>/dev/null | sed 's/^wine-//; s/ .*//') || VERSION=unknown
NAME=leyline-runtime-$VERSION-x86_64            # the folder inside
FILE=leyline-runtime-x86_64                       # the download, the same name each release
(( LOCAL )) && { NAME+=-local-test; FILE+=-local-test; }
WORK=$(mktemp -d "${TMPDIR:-/tmp}/leyline-runtime.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
STAGE=$WORK/$NAME

print -r -- "Copying the runtime..."
cp -R "$RT" "$STAGE"
mkdir -p "$STAGE/lib"

print -r -- "Copying the libraries..."
local f real
for f in $DEPS/*.dylib; do
  real=${f:A}
  if [[ $real == *CrossOver.app/* ]] && (( ! LOCAL )); then
    die "${f:t} comes from CrossOver ($real). Its files aren't ours to publish. Use libraries from elsewhere (Homebrew's x86_64 bottles, or your own builds), or add --local-test to try packaging on this Mac only."
  fi
  if [[ -L $f && ${f:A:h} == ${DEPS} ]]; then
    ln -sf "${f:A:t}" "$STAGE/lib/${f:t}"           # a link to a sibling stays a link
  else
    cp -L "$f" "$STAGE/lib/${f:t}"; chmod u+w "$STAGE/lib/${f:t}"
  fi
done

is_macho() { [[ $(/usr/bin/file -b "$1") == Mach-O* ]] }

print -r -- "Pointing library paths into the package..."
local -a machos; local r line rel
for f in $STAGE/bin/*(.) $STAGE/lib/wine/x86_64-unix/*(.) $STAGE/lib/*.dylib(.); do is_macho "$f" && machos+=("$f"); done
for f in $machos; do
  # Drop every absolute library search path; keep @loader_path/ ones.
  for r in ${(f)"$(otool -l "$f" | awk '/LC_RPATH/ { getline; getline; print $2 }')"}; do
    [[ $r == /* ]] && install_name_tool -delete_rpath "$r" "$f" 2>/dev/null
  done
  case ${f#$STAGE/} in
    bin/*)                  rel=@loader_path/../lib ;;
    lib/wine/x86_64-unix/*) rel=@loader_path/../.. ;;
    lib/*)                  rel=@loader_path ;;
  esac
  otool -l "$f" | grep -q "path $rel " || install_name_tool -add_rpath "$rel" "$f" 2>/dev/null
  # Libraries that name themselves or their dependencies by an absolute build path use @rpath instead.
  if [[ $f == $STAGE/lib/*.dylib ]]; then install_name_tool -id "@rpath/${f:t}" "$f" 2>/dev/null; fi
  for line in ${(f)"$(otool -L "$f" | tail -n +2 | awk '{ print $1 }')"}; do
    case $line in
      /usr/lib/*|/System/*|@*) ;;
      *) [[ -e $STAGE/lib/${line:t} ]] && install_name_tool -change "$line" "@rpath/${line:t}" "$f" 2>/dev/null ;;
    esac
  done
done

print -r -- "Removing the build machine's home folder from the files..."
local home=$HOME repl
repl=${${:-/opt/leyline/build/________________________________________}[1,${#home}]}
export LL_FROM=$home LL_TO=$repl
grep -rlF --null -- "$home" "$STAGE" | xargs -0 perl -0777 -pi -e 's/\Q$ENV{LL_FROM}\E/$ENV{LL_TO}/g' || true
if grep -rqF -- "$home" "$STAGE"; then die "The home folder is still in: $(grep -rlF -- "$home" "$STAGE" | head -3)"; fi

print -r -- "Signing..."
for f in $machos; do codesign --force --sign - "$f" 2>/dev/null; done

print -r -- "Checking..."
local bad=0
for f in $machos; do
  for line in ${(f)"$(otool -L "$f" | tail -n +2 | awk '{ print $1 }')"}; do
    case $line in /usr/lib/*|/System/*|@*) ;; *) print -u2 -r -- "  ${f#$STAGE/} still links $line"; bad=1 ;; esac
  done
  otool -l "$f" | awk '/LC_RPATH/ { getline; getline; print $2 }' | grep -q '^/' && { print -u2 -r -- "  ${f#$STAGE/} still searches an absolute folder"; bad=1 }
done
# Build folders in temporary space would be read at run time from a place anyone can create.
for f in $machos; do
  if strings -a "$f" | grep -qE '^/(private/(tmp|var/folders)|var/folders)/'; then
    print -u2 -r -- "  ${f#$STAGE/} has a path in temporary space: $(strings -a "$f" | grep -E '^/(private/(tmp|var/folders)|var/folders)/' | head -1)"; bad=1
  fi
done
(( ! bad )) || die "Some files still point outside the package."
# Run it from a different place than it was built in.
mv "$STAGE" "$WORK/moved"
"$WORK/moved/bin/wine" --version >/dev/null || die "The packaged wine doesn't start."
mv "$WORK/moved" "$STAGE"

cat >"$STAGE/LEYLINE-RUNTIME.txt" <<EOF
Leyline runtime $VERSION for macOS (x86_64, runs on Apple silicon through Rosetta 2).
Wine from CodeWeavers' CrossOver source with Leyline's patches: https://github.com/leylinehq/leyline
Wine is LGPL 2.1 or later. Its license and those of the libraries it carries (MoltenVK, FreeType, GnuTLS,
Nettle, GMP, libtasn1, SDL2) are in share/leyline/licenses. The libraries are built from their official
releases by launcher/build-runtime-libs.sh in the same repository.
Packaged by package-runtime.sh. Install it with: leyline runtime install <this file or its URL>
EOF
# Licenses: Wine's (from WINE_SOURCE, the source tree it was built from) and each library's.
mkdir -p "$STAGE/share/leyline/licenses"
for f in ${WINE_SOURCE:-${RT:h:h}/sources/wine}/(COPYING.LIB|LICENSE|AUTHORS)(N.); do
  mkdir -p "$STAGE/share/leyline/licenses/wine"; cp "$f" "$STAGE/share/leyline/licenses/wine/"
done
[[ -d $DEPS/licenses ]] && cp -R "$DEPS/licenses/." "$STAGE/share/leyline/licenses/"
[[ -f $STAGE/share/leyline/licenses/wine/COPYING.LIB ]] || print -u2 -r -- "Note: Wine's COPYING.LIB wasn't found; set WINE_SOURCE to Wine's source folder."

print -r -- "Compressing..."
tar -C "$WORK" -cf - "$NAME" | xz -T0 -6 >"$OUT/$FILE.tar.xz"
( cd "$OUT" && shasum -a 256 "$FILE.tar.xz" >"$FILE.tar.xz.sha256" )
print -r -- "$OUT/$FILE.tar.xz ($(du -h "$OUT/$FILE.tar.xz" | cut -f1)), holding $NAME"
cat "$OUT/$FILE.tar.xz.sha256"
