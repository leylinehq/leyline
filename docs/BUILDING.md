# Building Leyline

Two things to build: the **app** (quick) and the **Wine runtime** (slow, scripted).

## The app

You need a Mac with Xcode 16 or later.

```sh
cd launcher
./build-app.sh            # produces launcher/build/Leyline.app
./build-app.sh --install  # also copies it to ~/Applications
```

`build-app.sh` runs `swift build -c release`, bundles the `leyline` CLI and the icon, writes the `Info.plist` and ad-hoc signs the result. The app is a SwiftUI package in `launcher/app`; the CLI is a single zsh script in `launcher/cli/leyline`.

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

## What we don't give you

- **D3DMetal.** It's Apple's. Get the Game Porting Toolkit from Apple and point Leyline at it.
- **A prebuilt runtime.** Not yet. When we publish one, it will come with the exact source and patches it was built from.

## Getting help

If a step fails, open an [issue](https://github.com/leylinehq/leyline/issues/new/choose) with the failing command and its output.
