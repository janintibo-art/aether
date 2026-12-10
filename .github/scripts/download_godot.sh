#!/usr/bin/env bash
set -euo pipefail
BASE="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable"
mkdir -p ~/godot_dl/templates
cd ~/godot_dl
curl -fsSL -o godot.zip "${BASE}/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip"
unzip -q -o godot.zip
mv "Godot_v${GODOT_VERSION}-stable_linux.x86_64" godot
rm godot.zip
curl -fsSL -o templates.tpz "${BASE}/Godot_v${GODOT_VERSION}-stable_export_templates.tpz"
unzip -q -o -j templates.tpz templates/version.txt templates/windows_release_x86_64.exe templates/windows_debug_x86_64.exe templates/android_source.zip templates/android_release.apk templates/android_debug.apk -d templates
rm templates.tpz
curl -fsSL -o vendors.zip "https://github.com/GodotVR/godot_openxr_vendors/releases/download/${VENDORS_VERSION}-stable/godotopenxrvendorsaddon.zip"
ls -la ~/godot_dl ~/godot_dl/templates
