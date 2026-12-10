#!/usr/bin/env bash
set -euo pipefail
chmod +x ~/godot_dl/godot
sudo ln -sf ~/godot_dl/godot /usr/local/bin/godot
TPL=~/.local/share/godot/export_templates/${GODOT_VERSION}.stable
mkdir -p "$TPL"
cp ~/godot_dl/templates/* "$TPL/"
MINOR=$(echo "$GODOT_VERSION" | cut -d. -f1-2)
mkdir -p ~/.config/godot
SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/local/lib/android/sdk}}"
JDK="${JAVA_HOME:-/usr/lib/jvm/temurin-17-jdk-amd64}"
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$SDK" "$JDK" > ~/.config/godot/editor_settings-${MINOR}.tres
godot --headless --version
