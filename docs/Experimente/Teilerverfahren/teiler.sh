#!/bin/sh
# Baut die Prototypen nach build/ (nicht in git) und startet build/teiler mit den Argumenten.
set -eu
cd "$(dirname "$0")"
mkdir -p build
export TMPDIR="$PWD/build"
xcrun clang++ -std=c++20 -O3 teiler.cpp -o build/teiler
xcrun clang++ -std=c++20 -O3 flaeche.cpp -o build/flaeche
xcrun swiftc -O flaeche.swift -o build/flaeche_swift
exec ./build/teiler "$@"
