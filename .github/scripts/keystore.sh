#!/usr/bin/env bash
set -euo pipefail
KS="$RUNNER_TEMP/aether.keystore"
PASS="${KEYSTORE_PASS:-}"
if [ -n "${KEYSTORE_B64:-}" ]; then
  echo "$KEYSTORE_B64" | base64 -d > "$KS"
  echo "Clé de signature fournie par le secret AETHER_KEYSTORE_BASE64."
else
  PASS="aether-temporaire"
  keytool -genkeypair -keystore "$KS" -alias aether -keyalg RSA -keysize 2048 -validity 10000 -storepass "$PASS" -keypass "$PASS" -dname "CN=AETHER, O=janintibo-art, C=FR"
  echo "::warning::Aucune clé AETHER_KEYSTORE_BASE64 : clé temporaire. Désinstaller l'ancienne version sur le casque avant d'installer la nouvelle."
fi
{
  echo "GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$KS"
  echo "GODOT_ANDROID_KEYSTORE_RELEASE_USER=aether"
  echo "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$PASS"
} >> "$GITHUB_ENV"
