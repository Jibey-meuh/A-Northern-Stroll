#!/bin/bash
# Serveur permanent : prend la dernière version publiée du jeu et le Godot qui va avec. Lancé par le système avant chaque démarrage, sans droits d'administrateur.
principal() {
  set -e; D=/opt/northern-stroll; cd "$D/code"; BR=$(cat "$D/branche" 2>/dev/null || echo main)
  git fetch -q --depth 1 origin "$BR"; git reset -q --hard FETCH_HEAD
  V=$(sed -n 's/^V=\([0-9.]*\);.*/\1/p' outils/installer.sh); case $(uname -m) in aarch64) A=arm64;; *) A=x86_64;; esac; N=Godot_v$V-stable_linux.$A
  if [ ! -x "$D/godot/$N" ]; then
    T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; cd "$T"; B=https://github.com/godotengine/godot/releases/download/$V-stable
    curl -fLsS -o "$N.zip" "$B/$N.zip"; curl -fLsS -o sommes.txt "$B/SHA512-SUMS.txt"; grep " $N.zip\$" sommes.txt | sha512sum -c - > /dev/null
    unzip -qo "$N.zip"; mkdir -p "$D/godot"; rm -f "$D"/godot/*; chmod +x "$N"; mv "$N" "$D/godot/$N"; cd "$D/code"
  fi
  ln -sfn "$D/godot/$N" "$D/godot/godot"
  S=$(git rev-parse HEAD); [ "$(cat "$D/prete" 2>/dev/null)" = "$S $V" ] || { "$D/godot/godot" --headless --import --path jeu > /dev/null 2>&1; echo "$S $V" > "$D/prete"; }
  echo "Version $(sed -n 's/^config\/version="\(.*\)"/\1/p' jeu/project.godot) prête"
}
principal "$@"; exit
