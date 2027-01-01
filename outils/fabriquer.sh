#!/bin/bash
# Fabrique l'application Android : outils/fabriquer.sh  ->  export/northern-stroll.apk (clé de test locale, jamais dans le dépôt)
set -e; cd "$(dirname "$0")/.."; mkdir -p export
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$PWD/outils/test.keystore" GODOT_ANDROID_KEYSTORE_RELEASE_USER=test GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${CLE_TEST:-northern}"
# Le numéro de version vient de project.godot : 0.2.1 donne le code Android 201
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' jeu/project.godot); IFS=. read -r A B C <<< "$V"
sed -i "s/^version\/code=.*/version\/code=$((A * 10000 + B * 100 + C))/; s/^version\/name=.*/version\/name=\"$V\"/" jeu/export_presets.cfg
sed -i "s/^config\/date=.*/config\/date=\"$(TZ=Europe/Paris date +%F)\"/" jeu/project.godot   # date de fabrication, affichée à l'accueil
exporter() { godot --headless --path jeu --export-release Android "/tmp/$1" && cp "/tmp/$1" export/; }
rm -f export/*.apk
exporter northern-stroll.apk                      # tous les téléphones, même anciens (32 bits)
trap "sed -i 's/^architectures\/armeabi-v7a=.*/architectures\/armeabi-v7a=true/' jeu/export_presets.cfg" EXIT
sed -i 's/^architectures\/armeabi-v7a=.*/architectures\/armeabi-v7a=false/' jeu/export_presets.cfg
exporter "northern-stroll-$V.apk"                 # téléphones 64 bits : deux fois plus léger
ls -lh export/
