#!/usr/bin/env bash
# Builds the folder that goes beside the game: tools/cartridge/ears/build.sh <out folder>. Works on Windows (Git Bash) and
# Linux; needs the .NET 8 SDK. The copy to give her is the one GitHub makes (.github/workflows/ears.yml), which also has
# Microsoft's C++ runtime in it, so her laptop needs nothing installed.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$1"
model_sum=4baf70dd0d7c4247ba2b81fafd9c01005ac77c2f9ef064e00dcf195d0e2fdd2f
mkdir -p "$out"
dotnet publish "$here/PipEars.csproj" -c Release -f net8.0-windows10.0.19041.0 -r win-x64 --self-contained true -o "$out"
if ! echo "$model_sum  $out/words.bin" | sha256sum -c - >/dev/null 2>&1; then
  curl -fsSL -o "$out/words.bin" https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en-q5_1.bin
  echo "$model_sum  $out/words.bin" | sha256sum -c -
fi
cp "$here/rap_brief.txt" "$out/"
