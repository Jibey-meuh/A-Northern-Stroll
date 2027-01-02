#!/bin/bash
# Tous les essais de « solo », en plusieurs parties lancées ensemble (environ quatre fois plus vite) : bash outils/essais.sh [partie…]
# Chaque partie a ses propres sauvegardes. Détail dans /tmp/essais/
cd "$(dirname "$0")/../jeu"; D=/tmp/essais; rm -rf $D; mkdir -p $D
P=("$@"); [ $# -gt 0 ] || P=("solo court" tourner accueil villes villages animaux cuisine repas difficultes champignons fleurs tresors etablis habits foret marais monts evenements passants menus retour ombre coffres ateliers usure argent pose partage)
un() { n=${1// /_}; mkdir -p "$2/$n"; XDG_DATA_HOME="$2/$n" timeout 280 godot --headless --script res://test/essai.gd -- $1 > "$2/$n.log" 2>&1; echo "$n : $(grep -c '  OK ' "$2/$n.log") OK, $(grep -c '  RATÉ' "$2/$n.log") raté(s), $(grep -c 'SCRIPT ERROR' "$2/$n.log") erreur(s)$(grep -q '^FIN' "$2/$n.log" || echo ', PAS FINI')"; }
export -f un; printf '%s\n' "${P[@]}" | xargs -d '\n' -P 7 -I{} bash -c 'un "$1" "$2"' _ {} $D
grep -h 'RATÉ \|SCRIPT ERROR\|sans traduction' -A1 $D/*.log
