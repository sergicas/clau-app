#!/bin/bash
# Comprova si el so satura a cada pas del curs (sense altaveu). Amb un número de lliçó, en desa els .wav a build/so/.
set -e
cd "$(dirname "$0")/.."
mkdir -p build/so
swiftc -O -o build/prova-so Clau/Music.swift Clau/Course.swift Clau/Pitch.swift proves/so/main.swift 2>&1 | grep -E "error" || true
./build/prova-so "$@" | tee build/so/so.txt
