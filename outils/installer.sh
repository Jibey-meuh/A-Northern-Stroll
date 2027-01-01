#!/bin/bash
# Installe Godot 4.7.2, les modèles d'export Android et le SDK Android dans /opt/godot (environ 1 min 30). À lancer une fois par nouvelle machine.
set -e
V=4.7.2; B=https://github.com/godotengine/godot/releases/download/$V-stable; D=${DL:-/tmp/godot-dl}; O=/opt/godot; S=$O/sdk; mkdir -p $D $O $S/cmdline-tools; cd $D
Z=Godot_v$V-stable_linux.x86_64.zip; M=Godot_v$V-stable_export_templates.tpz
[ -f $Z ] || curl -fLsS -o $Z $B/$Z & [ -f $M ] || curl -fLsS -o $M $B/$M & [ -f sums.txt ] || curl -fLsS -o sums.txt $B/SHA512-SUMS.txt & wait
sha512sum --ignore-missing -c sums.txt
unzip -qo $Z -d $O; ln -sf $O/Godot_v$V-stable_linux.x86_64 /usr/local/bin/godot
T=~/.local/share/godot/export_templates/$V.stable; mkdir -p $T; unzip -qojd $T $M templates/android_debug.apk templates/android_release.apk templates/version.txt
if [ ! -d $S/build-tools ]; then
  [ -f clt.zip ] || { C=$(curl -fsS https://dl.google.com/android/repository/repository2-3.xml | grep -oE 'commandlinetools-linux-[0-9]+_latest.zip' | sort -u | tail -1); curl -fsS -o clt.zip https://dl.google.com/android/repository/$C; }
  unzip -qo clt.zip -d $S/cmdline-tools; rm -rf $S/cmdline-tools/latest; mv $S/cmdline-tools/cmdline-tools $S/cmdline-tools/latest
  yes | $S/cmdline-tools/latest/bin/sdkmanager "platform-tools" "build-tools;36.0.0" > /tmp/sdk.log 2>&1 || { tail -5 /tmp/sdk.log; exit 1; }
fi
# Réglages de l'éditeur : chemins du SDK et de Java
J=$(dirname $(dirname $(readlink -f $(which java)))); C=~/.config/godot; mkdir -p $C
printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' $S $J > $C/editor_settings-4.7.tres
godot --headless --version
