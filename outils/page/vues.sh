#!/bin/bash
# Refait les images de la page (gourdin, village, aurore) en anglais et en français : bash outils/page/vues.sh   ->  captures/page-en.jpg, captures/page-fr.jpg
set -e; cd "$(dirname "$0")/../.."
export XDG_DATA_HOME=$(mktemp -d)
xvfb-run -a godot --path jeu --rendering-driver opengl3 --script res://test/essai.gd -- photos_page > /tmp/vues.log 2>&1 || { tail -5 /tmp/vues.log; exit 1; }
cd "$XDG_DATA_HOME/godot/app_userdata/A Northern Stroll"
for l in en fr; do convert page_gourdin_$l.png page_village_$l.png page_aurore_$l.png +append -quality 86 "$OLDPWD/captures/page-$l.jpg"; done
