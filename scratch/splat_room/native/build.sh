#!/usr/bin/env bash
# Builds SplatSorter for Linux, Windows and Android into ../bin.
# Needs: GODOT, gcc, x86_64-w64-mingw32-gcc (apt: gcc-mingw-w64-x86-64) and NDK (an unpacked Android NDK).
set -euo pipefail
cd "$(dirname "$0")"
"$GODOT" --headless --dump-gdextension-interface > /dev/null
flags="-O3 -ffast-math -shared -fPIC -Wall -I."
mkdir -p ../bin
gcc $flags splat_sorter.c -o ../bin/splat_sorter.linux.x86_64.so -lm
x86_64-w64-mingw32-gcc $flags splat_sorter.c -o ../bin/splat_sorter.windows.x86_64.dll -static -s
"$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang" $flags -Wl,-z,max-page-size=16384 \
	splat_sorter.c -o ../bin/libsplat_sorter.android.arm64.so -s -lm
rm gdextension_interface.h
ls -l ../bin
