#!/bin/bash
# Met en ligne la page de téléchargement et les APK de export/ : bash outils/publier.sh   (avec « essai » : prépare /tmp/page sans rien envoyer)
# La branche « apk » n'a qu'un commit, remplacé à chaque version, pour que le dépôt reste léger.
set -e; cd "$(dirname "$0")/.."
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' jeu/project.godot); D=$(sed -n 's/^config\/date="\(.*\)"/\1/p' jeu/project.godot)
L="export/northern-stroll-$V.apk"; U=export/northern-stroll.apk; [ -f "$L" ] && [ -f "$U" ]
mo() { echo $(( ($(stat -c %s "$1") + 500000) / 1000000 )); }
P=/tmp/page; rm -rf $P; mkdir $P; cp "$L" "$U" LICENSE $P/; cp jeu/icone.png $P/; cp jeu/police/Grandstander.ttf $P/police.ttf; cp jeu/police/OFL.txt $P/; for l in en fr; do cp captures/page-$l.jpg $P/capture-$l.jpg; done; touch $P/.nojekyll
sed "s/%VERSION%/$V/g; s/%DATE%/$D/g; s/%MO%/$(mo "$L")/g; s/%MO2%/$(mo "$U")/g" outils/page/index.html > $P/index.html
python3 outils/page/versions.py CHANGELOG.md $P/index.html   # l'onglet « Versions »
S=$(git rev-parse HEAD)
printf '# A Northern Stroll %s (Android)\n\nThis branch only holds the download page and the app. Source code: [commit %s](https://github.com/Jibey-meuh/A-Northern-Stroll/tree/%s), under GPL v3.\n' "$V" "${S:0:7}" "$S" > $P/README.md
[ "$1" = essai ] && exit
VIEUX=$(git ls-remote origin refs/heads/apk | cut -f1)
export GIT_INDEX_FILE=/tmp/page.index; rm -f $GIT_INDEX_FILE
git --work-tree=$P add -A -f .; C=$(git commit-tree "$(git write-tree)" -m "Application Android $V")
git push --force-with-lease="apk:$VIEUX" origin "$C:refs/heads/apk"
