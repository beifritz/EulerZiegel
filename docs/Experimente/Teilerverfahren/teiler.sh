#!/bin/sh
# Baut den Prototyp nach build/teiler (nicht in git) und startet ihn mit den Argumenten.
set -eu
cd "$(dirname "$0")"
mkdir -p build
export TMPDIR="$PWD/build"
xcrun clang++ -std=c++20 -O3 teiler.cpp -o build/teiler
exec ./build/teiler "$@"
