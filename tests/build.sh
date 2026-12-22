#!/bin/sh
# Builds the test bench on any Linux machine with Mesa.
cd "$(dirname "$0")/.."; mkdir -p /tmp/o
for f in engine/base engine/assets engine/gfx_gl engine/synth game/land game/world game/actors game/play game/explore game/ui tests/bench; do o=/tmp/o/$(basename $f).o; if [ ! -f $o ] || [ $f.cpp -nt $o ] || [ -n "$(find engine game platform -name '*.h' -newer $o)" ]; then echo "g++ -std=c++20 -O2 -g1 -Wall -Wno-misleading-indentation $SAN -c $f.cpp -o $o"; fi; done | xargs -P 2 -I{} sh -c "{}" || exit 1
g++ $SAN /tmp/o/*.o -o /tmp/bench -l:libEGL.so.1 -l:libGLESv2.so.2 -lpthread
