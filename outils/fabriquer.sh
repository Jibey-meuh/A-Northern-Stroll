#!/bin/bash
# Fabrique l'application Android : outils/fabriquer.sh  ->  export/northern-stroll.apk (clé de test locale, jamais dans le dépôt)
set -e; cd "$(dirname "$0")/.."; mkdir -p export
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$PWD/outils/test.keystore" GODOT_ANDROID_KEYSTORE_RELEASE_USER=test GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${CLE_TEST:-northern}"
godot --headless --path jeu --export-release Android /tmp/northern-stroll.apk
cp /tmp/northern-stroll.apk export/; ls -lh export/
