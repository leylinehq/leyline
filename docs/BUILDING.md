# Building Leyline

Two things to build: the **app** (quick) and the **Wine runtime** (slow, scripted).

## The app

You need a Mac with Xcode 16 or later.

```sh
cd launcher
./build-app.sh            # produces launcher/build/Leyline.app
./build-app.sh --install  # also copies it to ~/Applications (or: --install /Applications)
```

`build-app.sh` runs `swift build -c release`, bundles the `leyline` CLI and the icon, writes the `Info.plist` and signs the result. With a "Developer ID Application" certificate in your keychain it signs with that, under the hardened runtime and the permissions in `launcher/app/Leyline.entitlements`, so macOS keeps the microphone, camera and folder permissions you grant from one build to the next. Without one it signs ad hoc, and macOS asks again after each build.

To notarize, save your credentials once (`xcrun notarytool store-credentials leyline-notary`, which asks for your Apple ID, an app-specific password and your team ID), then run `./build-app.sh --notarize`. It submits the app to Apple, waits, and staples the ticket to it. The app is a SwiftUI package in `launcher/app`; the CLI is a single zsh script in `launcher/cli/leyline`.

## The Wine runtime

Leyline's runtime is Wine 11.0 from the open-source tree in [CodeWeavers' CrossOver 26.3 sources](https://www.codeweavers.com/crossover/source), with the patches in [`patches/`](../patches) applied. It is built as **x86_64** and runs under Rosetta 2, the way CrossOver's own Wine does.

### 1. Get the source

Download `crossover-sources-<version>.tar.gz` from CodeWeavers and unpack it. The Wine tree is its `sources/wine` folder.

### 2. Apply the patches

From the root of the Wine tree:

```sh
for p in /path/to/leyline/patches/*.patch; do
  patch -p1 < "$p" || { echo "failed: $p"; break; }
done
```

The patches are written against the 26.3 tree. On another version they may need small adjustments; each one is short.

### 3. Install the build tools

```sh
softwareupdate --install-rosetta --agree-to-license
brew install bison flex mingw-w64 pkgconf freetype gnutls sdl2
```

The x86_64 build needs x86_64 copies of its libraries (`freetype`, `gnutls`, `SDL2` and their dependencies) in a directory you point `LDFLAGS` at. We build them from source into one folder and record it with `-Wl,-rpath`; an x86_64 Homebrew under Rosetta in `/usr/local` is another way to get them. The dylibs are found at run time, so configure with their bare names, for example `ac_cv_lib_soname_freetype=libfreetype.6.dylib`.

### 4. Configure and build

Run everything under Rosetta:

```sh
export MACOSX_DEPLOYMENT_TARGET=14.0
export CC="clang -arch x86_64" CXX="clang++ -arch x86_64"
export CFLAGS="-O2 -g0" CROSSCFLAGS="-O2 -g0"
export ac_cv_func_pipe2=no      # newer SDKs expose pipe2, older deployment targets lack it

mkdir obj && cd obj
arch -x86_64 ../configure --prefix="$HOME/Leyline/runtime" \
  --enable-archs=i386,x86_64 --with-mingw \
  --without-x --without-wayland --without-oss --without-alsa --without-pulse \
  --with-coreaudio --with-cups --with-freetype --with-gnutls --with-sdl --with-vulkan \
  --without-gstreamer --without-krb5 --without-netapi --without-gssapi \
  --disable-tests --disable-winebth_sys

arch -x86_64 make -j"$(sysctl -n hw.ncpu)"
arch -x86_64 make install-lib
```

This is the configuration we build and test with. Expect it to take a while.

### 5. Check it

```sh
"$HOME/Leyline/runtime/bin/wine" --version
```

Then follow [INSTALL.md](INSTALL.md) from "Point Leyline at your runtime".

## Components

The graphics and video layers are built or downloaded separately, each pinned to a version and SHA-256:

```sh
# DXVK: CodeWeavers' DXVK 1.10.3 source, with patches/dxvk (mingw-w64 12+, and geometry shaders and
# cull distance made optional, which Khronos's MoltenVK doesn't offer). Needs meson, ninja, glslangValidator,
# mingw-w64 and winebuild from your Wine build.
WINEBUILD=~/wine-build/tools/winebuild/winebuild launcher/build-dxvk.sh <dxvk source> <output folder>

# Video: GStreamer 1.28 (with GLib, libffi and PCRE2) from their releases, and winegstreamer from the same
# Wine source. Needs meson, ninja, Homebrew's bison (brew install bison) and mingw-w64.
launcher/build-gstreamer.sh <wine source> <wine build folder> <output folder>

leyline components install dxvk <output>/dxvk-v1.10.3-macos.tar.xz
leyline components install gstreamer <output>/gstreamer-1.28.10.tar.xz
leyline components install dxmt                 # DXMT's own release
leyline components install gptk <Apple's .dmg>  # D3DMetal
```

## Translations

The app's strings live in `launcher/app/Localization/Localizable.xcstrings`. After changing the app's
text, refresh it and add translations:

```sh
cd launcher/app
swift build -c release -Xswiftc -emit-localized-strings -Xswiftc -emit-localized-strings-path -Xswiftc /tmp/loc
xcrun xcstringstool sync Localization/Localizable.xcstrings --stringsdata /tmp/loc/*.stringsdata
python3 Localization/merge.py Localization/Localizable.xcstrings <lang>.json...   # {"English": "translation"}
```

`build-app.sh` compiles the catalog into the app.

## What we don't give you

- **D3DMetal.** It's Apple's. Get the Game Porting Toolkit from Apple and point Leyline at it.
- **CrossOver.** Nothing in Leyline comes from it any more.

## Getting help

If a step fails, open an [issue](https://github.com/leylinehq/leyline/issues/new/choose) with the failing command and its output.
