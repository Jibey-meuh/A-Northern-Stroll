#!/bin/bash
# Installe un serveur permanent de A Northern Stroll sur une machine Ubuntu ou Debian (x86_64 ou ARM). À relancer sans risque : mot de passe et monde sont gardés.
# Sans question, pour un script de démarrage (cloud-init) : ajouter MOT="…" et, au choix, ILE="…" après sudo.
#   curl -fsSL https://raw.githubusercontent.com/Jibey-meuh/A-Northern-Stroll/main/outils/serveur.sh | sudo bash
principal() {
  set -e; D=/opt/northern-stroll; PORT=24680; U=stroll; BR=${BRANCHE:-main}
  [ "$(id -u)" = 0 ] || { echo "Ajoute « sudo » devant la commande."; exit 1; }
  CFG="$D/donnees/godot/app_userdata/A Northern Stroll/serveur.cfg"
  BON='^[A-Za-z0-9][A-Za-z0-9 _.-]{4,62}[A-Za-z0-9]$'; BONNE='^[A-Za-z -]{0,48}$'
  if [ ! -f "$CFG" ] && [ -n "${MOT:-}" ]; then
    [[ "$MOT" =~ $BON && "${ILE:-}" =~ $BONNE ]] || { echo "Mot de passe (6 à 64 lettres sans accent, chiffres ou espaces) ou code d'île incorrect."; exit 1; }
  elif [ ! -f "$CFG" ]; then
    while :; do
      read -rp "Choisis le mot de passe du village (6 à 64 lettres sans accent, chiffres ou espaces) : " MOT < /dev/tty
      [[ "$MOT" =~ $BON ]] && break; echo "Celui-là ne va pas."
    done
    while :; do
      read -rp "Code de l'île, trois mots (ou Entrée pour une île au hasard) : " ILE < /dev/tty
      [[ "$ILE" =~ $BONNE ]] && break; echo "Celui-là ne va pas."
    done
  fi
  echo "1/5 Outils nécessaires…"; export DEBIAN_FRONTEND=noninteractive; apt-get -o DPkg::Lock::Timeout=300 update -qq; apt-get -o DPkg::Lock::Timeout=300 install -yqq git curl unzip ca-certificates libfontconfig1 iptables > /dev/null
  if [ "$(free -m | awk '/^Mem:/{print $2}')" -lt 1500 ] && [ -z "$(swapon --noheadings 2>/dev/null)" ] && [ ! -f /swapfile ]; then   # petite machine : un peu de mémoire de secours
    fallocate -l 1G /swapfile && chmod 600 /swapfile && mkswap -q /swapfile && swapon /swapfile && echo "/swapfile none swap sw 0 0" >> /etc/fstab || echo "(pas de mémoire de secours, on continue)"
  fi
  echo "2/5 Le jeu…"; id $U > /dev/null 2>&1 || useradd --system --home-dir $D --shell /usr/sbin/nologin $U; mkdir -p "$(dirname "$CFG")"; echo "$BR" > $D/branche
  [ -d $D/code/.git ] || git clone -q --depth 1 -b "$BR" https://github.com/Jibey-meuh/A-Northern-Stroll.git $D/code
  [ -f "$CFG" ] || printf '[serveur]\n\nmot="%s"\nmonde="%s"\nport=%s\nmaj=true\n' "$MOT" "$ILE" $PORT > "$CFG"
  chown -R $U:$U $D; chmod 700 $D/donnees; chmod 600 "$CFG"
  echo "3/5 Godot (une à trois minutes)…"; runuser -u $U -- env HOME=$D bash $D/code/outils/maj-serveur.sh
  echo "4/5 Démarrage automatique…"
  cat > /etc/systemd/system/northern-stroll.service <<FIN
[Unit]
Description=A Northern Stroll
After=network-online.target
Wants=network-online.target

[Service]
User=$U
Environment=HOME=$D XDG_DATA_HOME=$D/donnees
ExecStartPre=-/bin/bash $D/code/outils/maj-serveur.sh
ExecStart=$D/godot/godot --headless --path $D/code/jeu -- serveur
Restart=always
RestartSec=10
TimeoutStartSec=900
NoNewPrivileges=true
ProtectSystem=strict
ReadWritePaths=$D
ProtectHome=true
PrivateTmp=true
PrivateDevices=true

[Install]
WantedBy=multi-user.target
FIN
  systemctl daemon-reload; systemctl enable -q northern-stroll; systemctl restart northern-stroll
  echo "5/5 Pare-feu de la machine…"
  if command -v ufw > /dev/null && ufw status | grep -q "^Status: active"; then ufw allow $PORT/udp > /dev/null
  elif ! iptables -C INPUT -p udp --dport $PORT -j ACCEPT 2> /dev/null; then   # chez Oracle, Ubuntu refuse tout sauf l'administration
    iptables -I INPUT -p udp --dport $PORT -j ACCEPT; if command -v netfilter-persistent > /dev/null; then netfilter-persistent save > /dev/null 2>&1; fi
  fi
  sleep 5; systemctl is-active -q northern-stroll || { echo "Le serveur n'a pas démarré. Regarde : sudo journalctl -u northern-stroll -n 30"; exit 1; }
  IP=$(curl -fsS --max-time 10 https://checkip.amazonaws.com || echo "(voir la page de ton hébergeur)")
  printf '\nC'"'"'est prêt ! Dans le jeu : Ajouter un serveur.\n  Adresse : %s\n  Mot de passe : celui que tu as choisi\nIl reste à ouvrir le port UDP %s sur la page de ton hébergeur.\n' "$IP" $PORT
}
principal "$@"; exit
