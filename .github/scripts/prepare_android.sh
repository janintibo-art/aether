#!/usr/bin/env bash
set -euo pipefail
RUN_NUMBER="${1:-1}"
rm -rf /tmp/vendors addons/godotopenxrvendors android
mkdir -p addons /tmp/vendors
unzip -q -o ~/godot_dl/vendors.zip -d /tmp/vendors
cp -r /tmp/vendors/asset/addons/godotopenxrvendors addons/
mkdir -p android/build
echo "${GODOT_VERSION}.stable" > android/.build_version
touch android/build/.gdignore
unzip -q -o ~/godot_dl/templates/android_source.zip -d android/build
chmod +x android/build/gradlew
sed -i "s/^version\/code=.*/version\/code=${RUN_NUMBER}/" export_presets.cfg
sed -i "s/^version\/name=\"\([0-9]*\.[0-9]*\)\.[0-9]*\"/version\/name=\"\1.${RUN_NUMBER}\"/" export_presets.cfg
grep -E "^version/" export_presets.cfg
