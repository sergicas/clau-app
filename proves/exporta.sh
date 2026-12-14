#!/bin/bash
# Escriu el curs de Clau (Clau/Course.swift) a android/app/src/main/assets/curs.json, per a l'app d'Android.
# Cal tornar-ho a fer cada vegada que canvia una lliçó.
set -e
cd "$(dirname "$0")/.."
mkdir -p build android/app/src/main/assets
swiftc -O -o build/exporta Clau/Music.swift Clau/Course.swift proves/exporta/main.swift
./build/exporta android/app/src/main/assets/curs.json
