#!/bin/sh
# Installs HomeLab Server on Proxmox VE. HomeLab runs in Docker, so it looks for the Docker you already have.
#   Docker found:       HomeLab goes in it (advised). Several of them: you choose which one.
#   No Docker:          creates a small machine (an unprivileged LXC container, official Debian), with Docker, then HomeLab in it.
# In Proxmox, click your server, then Shell, and paste:
#   curl -fsSL https://raw.githubusercontent.com/parsanet-fr/homelab-server/main/proxmox.sh | sh
#   (run it again)      updates HomeLab and shows a new address. It never installs it twice.
#   LANGUE=fr           messages en français
# Enter takes the advised choice.
#   MACHINE=100         puts HomeLab in the Docker of machine 100   (does not ask)
#   MACHINE=new         creates the small machine, even if you have Docker
#   PORT=8100           uses another port                           (default: 8099)
#   OUI=1               asks nothing, takes the advised choices
# For the small machine:
#   STOCKAGE=local-lvm  puts it on this storage                     (does not ask)
#   MEMOIRE=2048        gives it 2 GB of memory                     (does not ask)
#   RESEAU=vmbr1        uses another network                        (default: vmbr0)
# Your services and your other machines are never touched. If the installation fails, what it started is removed.
# The whole script is one function: nothing runs before the last line has arrived.
principal() {
set -u; PATH="$PATH:/usr/sbin:/usr/bin:/sbin:/bin"; export LC_ALL=C.UTF-8
SOURCE="${SOURCE:-https://raw.githubusercontent.com/parsanet-fr/homelab-server/main}"; RESEAU="${RESEAU:-vmbr0}"; STOCKAGE="${STOCKAGE:-}"; OUI="${OUI:-}"; IMAGE="${IMAGE:-}"
MARQUE=homelab-server; DISQUE=8; MEMOIRE="${MEMOIRE:-}"; MACHINE="${MACHINE:-}"; PORT="${PORT:-}"; ID=; TYPE=; NOM=; DEBUT=; MODELE=; PRIS=; JOURNAL=; DEJA=; EXISTE=
case "$MACHINE" in neuve|NEW|New) MACHINE=new;; esac
LANGUE="${LANGUE:-}"; [ -n "$LANGUE" ] || case "${LANG:-}" in fr*) LANGUE=fr;; *) LANGUE=en;; esac
m() { if [ "$LANGUE" = fr ]; then printf '%s\n' "$1"; else printf '%s\n' "$2"; fi; }
non() { printf '\n%s\n' "$1"; shift; for l in "$@"; do [ -z "$l" ] || printf '%s\n' "$l" | sed 's/^/  /'; done; exit 1; }
bout() { grep -E '^(E|Err|ERROR|error)[:]' "$JOURNAL" 2>/dev/null | tail -n 3 | grep . || tail -n "${1:-3}" "$JOURNAL" 2>/dev/null; }
# Runs inside the new machine. Never reads this script by mistake: its input is closed.
dedans() { pct exec "$ID" -- env LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin "$@" </dev/null; }
clavier() { ( : </dev/tty ) 2>/dev/null || non "$(m "HomeLab attend vos réponses, mais ne peut pas lire votre clavier ici." "HomeLab waits for your answers, but cannot read your keyboard here.")" "$(m "Collez la ligne dans le Shell de Proxmox." "Paste the line in the Shell of Proxmox.")"; }
# One question: the answer is in R, from 1 to $1. Enter takes 1, the advised choice.
choix() {
  while :; do
    printf '%s ' "$(m "Votre choix, puis Entrée [1] :" "Your choice, then Enter [1]:")"; read -r R </dev/tty || exit 130
    R=$(printf '%s' "$R" | tr -d '[:space:]'); R=${R:-1}
    case "$R" in *[!0-9]*|????*) ;; *) [ "$R" -ge 1 ] && [ "$R" -le "$1" ] && return 0;; esac
    m "Tapez un numéro de 1 à $1." "Type a number from 1 to $1."
  done
}
ligne() { sed -n "$1p"; }
# "name type free" lines (KiB) -> a numbered list. The first one is advised.
liste() { awk -v u="$(m Go GB)" -v v="$(m To TB)" -v l="$(m libres free)" -v c="$(m "(conseillé)" "(advised)")" '{ g=$2/1048576; if (g >= 1000) s=sprintf("%.1f %s", g/1024, v); else s=sprintf("%d %s", g, u); printf "  %d  %-18s %8s %s  %s\n", NR, $1, s, l, NR==1 ? c : "" }' | sed 's/ *$//'; }
attend() { k=0; while [ $k -lt "$1" ]; do eval "$2" && return 0; sleep 2; k=$((k+2)); done; return 1; }
range() {
  CODE=$?; trap - EXIT INT TERM HUP
  if [ -n "$DEBUT" ] && grep -qs "^tags:.*$MARQUE" "/etc/pve/lxc/$ID.conf"; then
    printf '\n'; m "HomeLab enlève la machine commencée..." "HomeLab is removing the machine it started..."
    { pct unlock "$ID"; pct stop "$ID"; pct destroy "$ID" --force 1 --purge 1; } >/dev/null 2>&1 </dev/null
    if [ -e "/etc/pve/lxc/$ID.conf" ]; then m "La machine $ID est encore là. Pour l'enlever : pct stop $ID; pct destroy $ID" "Machine $ID is still there. To remove it: pct stop $ID; pct destroy $ID"
    else m "C'est fait. Votre Proxmox est comme avant." "Done. Your Proxmox is as it was before."; fi
  fi
  [ -z "$PRIS" ] || pveam remove "$PRIS" >/dev/null 2>&1 </dev/null
  [ -z "$JOURNAL" ] || rm -f "$JOURNAL" "$JOURNAL".*; exit "$CODE"
}

# ---- The Docker you already have.
# Asked in each running machine: is Docker there, is HomeLab already in it, how many services, how much space is left (KiB). It only looks.
QUESTION='PATH="$PATH:/usr/local/bin:/usr/sbin:/sbin:/snap/bin"; command -v docker >/dev/null 2>&1 || { echo HL:rien:0:0; exit 0; }
R=$(docker info -f "{{.ServerVersion}}|{{.OSType}}|{{.DockerRootDir}}" 2>/dev/null) || { echo HL:ferme:0:0; exit 0; }
case "$R" in [0-9]*"|linux|"*) ;; *) echo HL:rien:0:0; exit 0;; esac
L=$(df -Pk "${R##*|}" 2>/dev/null | awk "NR==2{print \$4}"); N=$(docker ps -q 2>/dev/null | grep -c .); E=docker; docker container inspect homelab-centre >/dev/null 2>&1 && E=homelab
echo "HL:$E:$N:${L:-0}"'
# One line per machine: "type number name what services free". "ferme": Proxmox cannot look inside, or its Docker does not answer.
cherche() {
  dit() { V=$(grep -o 'HL:[a-z]*:[0-9]*:[0-9]*' | tail -1); printf '%s %s %s %s\n' "$1" "$2" "$3" "$(printf '%s' "${V:-HL:ferme:0:0}" | cut -d: -f2- | tr : ' ')" >>"$JOURNAL.vues"; }
  : >"$JOURNAL.vues"
  { timeout --foreground 30 pct list 2>/dev/null </dev/null | awk 'NR>1 && $2=="running" { print "lxc", $1, $NF }'; timeout --foreground 30 qm list 2>/dev/null </dev/null | awk 'NR>1 && $3=="running" { print "qemu", $1, $2 }'; } >"$JOURNAL.liste"
  # Four machines at a time: a small Proxmox stays at ease.
  k=0; while read -r Q I N; do (
    if [ "$Q" = lxc ]; then timeout --foreground 20 pct exec "$I" -- sh -c "$QUESTION" 2>/dev/null </dev/null
    elif timeout --foreground 8 qm agent "$I" ping >/dev/null 2>&1 </dev/null; then timeout --foreground 25 qm guest exec "$I" -- sh -c "$QUESTION" 2>/dev/null </dev/null; fi | dit "$Q" "$I" "$N") &
    k=$((k+1)); [ $((k%4)) != 0 ] || wait
  done <"$JOURNAL.liste"; wait
  command -v docker >/dev/null 2>&1 && sh -c "$QUESTION" 2>/dev/null </dev/null | dit hote 0 "$(hostname -s)"
  # The Docker that already runs the most services comes first. The one of Proxmox itself comes last.
  DOCKERS=$(awk '$4=="docker" && $6>=614400' "$JOURNAL.vues" | awk '{ print ($1=="hote"), $0 }' | sort -k1,1n -k6,6nr -k7,7nr | cut -d' ' -f2-)
  EXISTE=$(awk '$4=="homelab"' "$JOURNAL.vues" | head -1); FERMES=$(awk '$4=="ferme" { printf "%s%s (%s)", s, $3, $2; s=", " }' "$JOURNAL.vues")
}
prend() { TYPE=$1; ID=$2; NOM=$3; }
chez() { if [ "$TYPE" = hote ]; then m "le Docker de Proxmox, sur « $NOM »" "the Docker of Proxmox, on \"$NOM\""; else m "le Docker de « $NOM » (machine $ID)" "the Docker of \"$NOM\" (machine $ID)"; fi; }
colle() {
  printf '\n'; m "Dans Proxmox, cliquez sur la machine qui a Docker, puis sur Console. Collez-y cette ligne :" "In Proxmox, click the machine that has Docker, then Console. Paste this line there:"
  printf '\n  %s\n\n' "curl -fsSL $SOURCE/install.sh | $([ "$LANGUE" != fr ] || echo LANGUE=fr\ )sh"; exit 0
}
# Where HomeLab goes: TYPE, ID and NOM. TYPE=neuve: the small machine has to be created.
place() {
  [ "$MACHINE" != new ] || { TYPE=neuve; return; }
  m "HomeLab cherche Docker dans vos machines..." "HomeLab is looking for Docker in your machines..."; cherche
  if [ -n "$EXISTE" ]; then prend $EXISTE; m "HomeLab est déjà dans $(chez). Vos réglages sont gardés." "HomeLab is already in $(chez). Your settings are kept."; return; fi
  if [ -n "$MACHINE" ]; then
    L=$(printf '%s\n' "$DOCKERS" | awk -v i="$MACHINE" '$2==i'); [ -n "$L" ] || non "$(m "HomeLab ne trouve pas de Docker qui marche dans la machine $MACHINE." "HomeLab finds no working Docker in machine $MACHINE.")" "$(m "Il faut une machine allumée, avec Docker et 600 Mo libres." "It takes a running machine, with Docker and 600 MB free.")"
    prend $L; return
  fi
  [ -z "$STOCKAGE$MEMOIRE" ] || { TYPE=neuve; return; }
  C=$(printf '%s\n' "$DOCKERS" | grep -c .)
  if [ "$C" -gt 0 ]; then
    printf '\n'; if [ "$C" = 1 ]; then prend $DOCKERS; m "Vous avez déjà Docker : $(chez | sed 's/^le Docker de //')." "You already have Docker: $(chez | sed 's/^the Docker of //')."; else m "Vous avez déjà Docker, dans $C machines." "You already have Docker, in $C machines."; fi
    [ -z "$OUI" ] || { prend $(printf '%s\n' "$DOCKERS" | head -1); return; }
    clavier; printf '\n'; m "Où installer HomeLab ?" "Where should HomeLab go?"
    m "HomeLab est un petit programme Docker : 600 Mo. Vos services ne changent pas." "HomeLab is a small Docker program: 600 MB. Your services do not change."
    printf '%s\n' "$DOCKERS" | awk -v fr="$([ "$LANGUE" = fr ] && echo 1)" '{ g=$6/1048576; n=$5+0
      s = fr ? (n==0 ? "aucun service" : n (n==1 ? " service" : " services")) : (n==0 ? "no service" : n (n==1 ? " service" : " services"))
      t = $1=="hote" ? (fr ? "Proxmox lui-même (" $3 ")" : "Proxmox itself (" $3 ")") : $3 (fr ? " (machine " : " (machine ") $2 ")"
      printf "  %d  %s : %s, %d %s%s\n", NR, t, s, g, (fr ? "Go libres" : "GB free"), (NR==1 ? (fr ? "  (conseillé)" : "  (advised)") : "") }' | if [ "$LANGUE" = fr ]; then cat; else sed 's/ : /: /'; fi
    T=$C; if [ -n "$FERMES" ]; then T=$((T+1)); FERME=$T; printf '  %d  ' "$T"; m "Une autre machine, où Proxmox ne peut pas regarder : $FERMES" "Another machine, where Proxmox cannot look: $FERMES"; else FERME=; fi
    T=$((T+1)); printf '  %d  ' "$T"; m "Une petite machine neuve de $DISQUE Go. HomeLab y installe un Docker de plus  (pas conseillé)" "A new small machine of $DISQUE GB. HomeLab installs one more Docker in it  (not advised)"
    choix "$T"; [ "$R" != "$FERME" ] || colle
    if [ "$R" -le "$C" ]; then prend $(printf '%s\n' "$DOCKERS" | ligne "$R"); else TYPE=neuve; fi; return
  fi
  TYPE=neuve; printf '\n'; m "HomeLab a besoin de Docker. Il n'en a trouvé dans aucune machine allumée." "HomeLab needs Docker. It found none in the machines that are on."
  if [ -n "$FERMES" ] && [ -z "$OUI" ]; then
    m "Proxmox ne peut pas regarder dans : $FERMES." "Proxmox cannot look inside: $FERMES."
    clavier; printf '\n'; m "Avez-vous déjà Docker dans une de ces machines ?" "Do you already have Docker in one of these machines?"
    printf '  1  '; m "Oui. HomeLab vous donne la ligne à coller dedans" "Yes. HomeLab gives you the line to paste in it"
    printf '  2  '; m "Non. HomeLab crée une petite machine, y installe Docker, puis se met dedans" "No. HomeLab creates a small machine, installs Docker in it, then goes in it"
    choix 2; [ "$R" = 2 ] || colle
  fi
}
# Runs install.sh where Docker is. This Proxmox downloads it: the machine does not need curl. $@: what it is told besides.
telecharge() { F="$JOURNAL.sh"; [ -s "$F" ] || curl -fsSL "$SOURCE/install.sh" -o "$F" 2>"$JOURNAL" || non "$(m "HomeLab n'a pas pu être téléchargé." "HomeLab could not be downloaded.")" "$(bout)"; }
lance() {
  COULEUR=; [ -t 1 ] && COULEUR=1
  set -- env LC_ALL=C.UTF-8 PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/snap/bin LANGUE="$LANGUE" SOURCE="$SOURCE" COULEUR="$COULEUR" OUI=1 ${IMAGE:+IMAGE="$IMAGE"} ${PORT:+PORT="$PORT"} "$@"
  case "$TYPE" in
  hote) "$@" sh "$F" </dev/null;;
  # A virtual machine answers all at once, when it is done.
  qemu) qm guest exec "$ID" --pass-stdin 1 --timeout 600 -- "$@" sh -c 'T=$(mktemp -d); cat >"$T/i"; sh "$T/i" </dev/null >"$T/o" 2>&1; c=$?; base64 "$T/o" | tr -d "\n"; rm -rf "$T"; exit $c' <"$F" 2>"$JOURNAL" | perl -MJSON -MMIME::Base64 -0777 -ne '$r = eval { decode_json($_) } || {}; print decode_base64($r->{"out-data"} // ""); exit($r->{exitcode} // 1)';;
  *) pct exec "$ID" -- "$@" LIGNE="pct exec $ID -- docker exec -t homelab-centre /appli/homelab dis bienvenue" sh -c 'T=$(mktemp -d); cat >"$T/i"; sh "$T/i" </dev/null; c=$?; rm -rf "$T"; exit $c' <"$F";;
  esac
}
installe() { telecharge; [ "$TYPE" != qemu ] || m "Une minute ou deux, sans rien afficher..." "A minute or two, with nothing on screen..."; lance; }
# The port, in a Docker that already has services. Free: no question. Taken: HomeLab says by what, and proposes a free one.
port() {
  telecharge; PORT=${PORT:-8099}; L=
  while :; do
    case "$PORT" in 0*|*[!0-9]*|??????*) X=1;; *) X=; [ "$PORT" -le 65535 ] || X=1;; esac
    if [ -n "$X" ]; then m "Un port est un numéro de 1 à 65535." "A port is a number from 1 to 65535."; [ -n "$L" ] || L=8099
    else
      V=$(lance PORT_SEUL=1 </dev/null 2>/dev/null | tr -d '\r' | sed -n 's/^HL:port:\([0-9]*:[0-9]*:.*\)$/\1/p' | tail -1); [ -n "$V" ] || return 0
      V=${V#*:}; L=${V%%:*}; Q=${V#*:}; printf '\n'
      if [ -n "$Q" ]; then m "Le port $PORT est déjà pris par « $Q »." "Port $PORT is already used by \"$Q\"."; else m "Le port $PORT est déjà pris par un autre programme." "Port $PORT is already used by another program."; fi
      [ -z "$OUI" ] && ( : </dev/tty ) 2>/dev/null || { PORT=$L; m "HomeLab prend le port $PORT, qui est libre." "HomeLab takes port $PORT, which is free."; return 0; }
      m "Un port, c'est le numéro à la fin de l'adresse. Chaque programme a le sien. Le $L est libre." "A port is the number at the end of the address. Each program has its own. $L is free."
    fi
    clavier; printf '%s ' "$(m "Votre numéro, puis Entrée [$L] :" "Your number, then Enter [$L]:")"; read -r PORT </dev/tty || exit 130
    PORT=$(printf '%s' "$PORT" | tr -d '[:space:]'); [ -n "$PORT" ] || { PORT=$L; return 0; }
  done
}

# ---- What this needs. Nothing is created before all of it is there.
command -v pct >/dev/null 2>&1 && command -v pveam >/dev/null 2>&1 && command -v pvesm >/dev/null 2>&1 || non "$(m "Cette ligne est pour Proxmox." "This line is for Proxmox.")" "$(m "Dans Proxmox, cliquez sur votre serveur, puis sur Shell, et collez-la là." "In Proxmox, click your server, then Shell, and paste it there.")" "$(m "Vous avez Docker ? Collez plutôt celle-ci :" "You have Docker? Paste this one instead:")" "curl -fsSL $SOURCE/install.sh | LANGUE=$LANGUE sh"
[ "$(id -u)" = 0 ] || non "$(m "Il faut le compte root de Proxmox." "This needs the root account of Proxmox.")" "$(m "Dans Proxmox, cliquez sur votre serveur, puis sur Shell : vous y êtes déjà root." "In Proxmox, click your server, then Shell: you are already root there.")"
VERSION=$(pveversion 2>/dev/null | sed -n 's|^pve-manager/\([0-9]*\).*|\1|p'); ARCHI=$(dpkg --print-architecture 2>/dev/null)
case "$VERSION" in ''|[0-7]) non "$(m "HomeLab demande Proxmox 8 ou plus récent." "HomeLab needs Proxmox 8 or later.")";; 8) DEBIAN=12; BON=6.0.0-2;; *) DEBIAN=13; BON=6.0.5-2;; esac
JOURNAL=$(mktemp) || non "$(m "Le disque de Proxmox est plein." "The Proxmox disk is full.")"
trap range EXIT; trap 'exit 130' INT; trap 'exit 143' TERM HUP

# HomeLab already has its machine: it is updated, never created twice. The files of every node of the cluster are read.
DEJA=$(grep -ls "^tags:.*$MARQUE" /etc/pve/nodes/*/lxc/*.conf 2>/dev/null | head -1)
if [ -n "$DEJA" ]; then
  ID=${DEJA##*/}; ID=${ID%.conf}; CHEZ=${DEJA#/etc/pve/nodes/}; CHEZ=${CHEZ%%/*}
  [ "$CHEZ" = "$(hostname -s)" ] || non "$(m "HomeLab est déjà installé sur « $CHEZ », dans la machine $ID." "HomeLab is already installed on \"$CHEZ\", in machine $ID.")" "$(m "Collez cette ligne dans le Shell de « $CHEZ »." "Paste this line in the Shell of \"$CHEZ\".")"
  m "HomeLab a déjà sa machine : numéro $ID. Vos réglages sont gardés." "HomeLab already has its machine: number $ID. Your settings are kept."
  TYPE=lxc; pct status "$ID" </dev/null | grep -q running || pct start "$ID" >"$JOURNAL" 2>&1 </dev/null || non "$(m "La machine $ID ne démarre pas." "Machine $ID does not start.")" "$(bout)"
else place; fi

if [ "$TYPE" = neuve ]; then
  [ "$ARCHI" = amd64 ] || non "$(m "HomeLab ne sait créer sa machine que sur un processeur x86_64." "HomeLab can only create its machine on an x86_64 processor.")"
  # An older lxc-pve stops Docker from starting in this kind of machine (Proxmox bug 7006, fixed in November 2025).
  LXC=$(dpkg-query -W -f '${Version}' lxc-pve 2>/dev/null)
  if [ -n "$LXC" ] && dpkg --compare-versions "$LXC" lt "$BON"; then non "$(m "Mettez d'abord Proxmox à jour." "Update Proxmox first.")" "$(m "Sa version de lxc-pve ($LXC) empêche Docker de démarrer. Il faut la $BON ou une plus récente." "Its version of lxc-pve ($LXC) stops Docker from starting. Version $BON or later is needed.")" "$(m "Dans Proxmox : votre serveur, Mises à jour, Actualiser, puis Mettre à niveau. Recollez ensuite la ligne de HomeLab." "In Proxmox: your server, Updates, Refresh, then Upgrade. Then paste the HomeLab line again.")"; fi
  [ -d "/sys/class/net/$RESEAU/bridge" ] || non "$(m "Le réseau « $RESEAU » n'existe pas sur ce Proxmox." "There is no \"$RESEAU\" network on this Proxmox.")" "$(m "Dites lequel prendre, par exemple : ... | RESEAU=vmbr1 LANGUE=fr sh" "Say which one to use, for example: ... | RESEAU=vmbr1 sh")" "$(ls -d /sys/class/net/*/bridge 2>/dev/null | cut -d/ -f5 | grep -v '^fwbr\|^docker\|^br-' | tr '\n' ' ')"
  # Name, type, state, total, used, free (KiB). The disks of this server come before a network share.
  PLACES=$(pvesm status --content rootdir 2>"$JOURNAL" </dev/null | awk -v s="$STOCKAGE" 'NR>1 && $3=="active" && (s=="" || $1==s) { print ($2 ~ /^(dir|lvm|lvmthin|zfspool|btrfs)$/ ? 1 : 0), $6, $1 }' | sort -k1,1nr -k2,2nr)
  [ -n "$PLACES" ] || non "$(if [ -n "$STOCKAGE" ]; then m "Le stockage « $STOCKAGE » ne peut pas recevoir de machine." "The \"$STOCKAGE\" storage cannot hold a machine."; else m "Aucun stockage de ce Proxmox ne peut recevoir une machine." "No storage on this Proxmox can hold a machine."; fi)" "$(m "Dans Proxmox : Centre de données, Stockage, puis cochez « Conteneur » dans son contenu." "In Proxmox: Datacenter, Storage, then tick \"Container\" in its content.")" "$(bout)"
  BONS=$(printf '%s\n' "$PLACES" | awk -v g=$DISQUE '$2 >= g*1048576 { print $3, $2 }')
  [ -n "$BONS" ] || non "$(m "Il manque de la place : HomeLab demande $DISQUE Go." "Not enough space: HomeLab needs $DISQUE GB.")" "$(printf '%s\n' "$PLACES" | awk -v u="$(m Go GB)" '{ printf "%s : %.1f %s\n", $3, $2/1048576, u }')"
  # Where a Debian can be kept: the "local" storage first, then the one with the most free space.
  DEPOTS=$(pvesm status --content vztmpl 2>/dev/null </dev/null | awk 'NR>1 && $3=="active" { print ($1=="local"), $6, $1 }' | sort -k1,1nr -k2,2nr | awk '{ print $3, $2 }')
  # The Debian templates already here, the newest first: "version file storage". Older than Debian 12 is too old for HomeLab.
  LA=$(printf '%s\n' "$DEPOTS" | while read -r S _; do [ -z "$S" ] || pveam list "$S" 2>/dev/null </dev/null | sed -n 's|^\([^:]*\):vztmpl/\(debian-\([0-9]*\)-standard_\([^_]*\)_amd64\.tar[^ ]*\).*|\4 \2 \1 \3|p'; done | awk -v m=$DEBIAN '$4 >= 12 && $4 <= m { print $1, $2, $3 }' | sort -k1,1Vr -s)
  GARDE=$(printf '%s\n' "$DEPOTS" | awk '$2 >= 512000')
  [ -n "$LA$GARDE" ] || non "$(m "Aucun stockage ne peut recevoir le modèle de Debian." "No storage can hold the Debian template.")" "$(m "Dans Proxmox : Centre de données, Stockage, local, puis cochez « Modèle de conteneur » dans son contenu." "In Proxmox: Datacenter, Storage, local, then tick \"Container template\" in its content.")"
  ID=$(pvesh get /cluster/nextid 2>"$JOURNAL" </dev/null | tr -cd '0-9'); [ -n "$ID" ] || non "$(m "Proxmox n'a pas donné de numéro de machine." "Proxmox did not give a machine number.")" "$(bout)"
  COEURS=$(nproc 2>/dev/null || echo 1); [ "$COEURS" -le 2 ] || COEURS=2

  # ---- The questions. Nothing is created before the last Enter.
  OU=$(printf '%s\n' "$BONS" | awk 'NR==1 { print $1 }'); MODELE=$(printf '%s\n' "$LA" | awk 'NR==1 { print $2 }'); DEPOT=$(printf '%s\n' "$LA" | awk 'NR==1 { print $3 }')
  [ -n "$MODELE" ] || DEPOT=$(printf '%s\n' "$GARDE" | awk 'NR==1 { print $1 }')
  case "$MEMOIRE" in ''|*[!0-9]*) DIT=; MEMOIRE=1024;; *) DIT=1;; esac
  printf '\n'; m "HomeLab va créer une petite machine sur « $(hostname -s) », y installer Docker, puis se mettre dedans." "HomeLab is about to create a small machine on \"$(hostname -s)\", install Docker in it, then go in it."
  if [ -z "$OUI" ]; then
    clavier; m "La touche Entrée prend le choix conseillé." "The Enter key takes the advised choice."
    if [ -z "$STOCKAGE" ]; then
      printf '\n'; m "Sur quel disque ?" "On which disk?"
      m "C'est là que vivra HomeLab. Il lui faut $DISQUE Go." "This is where HomeLab will live. It needs $DISQUE GB."
      printf '%s\n' "$BONS" | liste; choix "$(printf '%s\n' "$BONS" | grep -c .)"; OU=$(printf '%s\n' "$BONS" | ligne "$R" | awk '{ print $1 }')
    fi
    if [ -z "$DIT" ]; then
      printf '\n'; m "Combien de mémoire ?" "How much memory?"
      m "1 Go suffit pour commencer. Vous pourrez changer plus tard, dans Proxmox." "1 GB is enough to start. You can change it later, in Proxmox."
      printf '  1  1 %s  %s\n  2  2 %s\n' "$(m Go GB)" "$(m "(conseillé)" "(advised)")" "$(m Go GB)"; choix 2; MEMOIRE=$((R*1024))
    fi
    printf '\n'; m "Quel Debian ?" "Which Debian?"
    m "Debian est le système de cette petite machine, comme Windows sur un PC." "Debian is the system of this small machine, like Windows on a PC."
    COMBIEN=$(printf '%s\n' "$LA" | grep -c .)
    [ "$COMBIEN" = 0 ] || printf '%s\n' "$LA" | awk -v s="$(m "déjà sur" "already on")" -v c="$(m "(conseillé)" "(advised)")" '{ d=$1; sub(/-.*/, "", d); printf "  %d  Debian %s, %s « %s »  %s\n", NR, d, s, $3, NR==1 ? c : "" }' | sed 's/ *$//' | if [ "$LANGUE" = fr ]; then cat; else sed 's/« /"/; s/ »/"/'; fi
    if [ -n "$GARDE" ]; then COMBIEN=$((COMBIEN+1)); printf '  %d  %s\n' "$COMBIEN" "$(m "Télécharger le dernier Debian $DEBIAN" "Download the latest Debian $DEBIAN")$([ "$COMBIEN" != 1 ] || m "  (conseillé)" "  (advised)")"; fi
    choix "$COMBIEN"
    if [ -n "$GARDE" ] && [ "$R" = "$COMBIEN" ]; then
      MODELE=; DEPOT=$(printf '%s\n' "$GARDE" | awk 'NR==1 { print $1 }'); N=$(printf '%s\n' "$GARDE" | grep -c .)
      if [ "$N" -gt 1 ]; then
        printf '\n'; m "Où garder ce Debian ?" "Where should this Debian be kept?"
        m "C'est un fichier d'environ 150 Mo. Il servira aussi à vos prochaines machines." "It is a file of about 150 MB. Your next machines can use it too."
        printf '%s\n' "$GARDE" | liste; choix "$N"; DEPOT=$(printf '%s\n' "$GARDE" | ligne "$R" | awk '{ print $1 }')
      fi
    else MODELE=$(printf '%s\n' "$LA" | ligne "$R" | awk '{ print $2 }'); DEPOT=$(printf '%s\n' "$LA" | ligne "$R" | awk '{ print $3 }'); fi
  fi
  if [ -n "$MODELE" ]; then SYSTEME="Debian $(printf '%s' "$MODELE" | sed 's/^debian-\([0-9]*\).*/\1/')"; else SYSTEME="Debian $DEBIAN"; fi
  printf '\n'
  m "Machine numéro $ID : $((MEMOIRE/1024)) Go de mémoire, $DISQUE Go sur « $OU », avec $SYSTEME." "Machine number $ID: $((MEMOIRE/1024)) GB of memory, $DISQUE GB on \"$OU\", with $SYSTEME."
  m "HomeLab y installe Docker, puis se met dedans. Vos autres machines ne changent pas." "HomeLab installs Docker in it, then goes in it. Your other machines do not change."
  if [ -z "$OUI" ]; then printf '\n%s ' "$(m "Appuyez sur Entrée pour commencer, ou sur Ctrl+C pour arrêter." "Press Enter to start, or Ctrl+C to stop.")"; read -r _ </dev/tty || exit 130; fi

  printf '\n'; m "1 sur 4 : Debian..." "1 of 4: Debian..."
  if [ -z "$MODELE" ]; then # downloaded: kept for the next machines, removed only if the installation fails
  pveam update >"$JOURNAL" 2>&1 </dev/null
  MODELE=$(pveam available --section system 2>>"$JOURNAL" </dev/null | awk '{ print $2 }' | grep "^debian-$DEBIAN-standard_.*_amd64\.tar" | sort -V | tail -1)
  [ -n "$MODELE" ] || non "$(m "Proxmox ne trouve pas le modèle de Debian $DEBIAN." "Proxmox cannot find the Debian $DEBIAN template.")" "$(m "Vérifiez que ce Proxmox a accès à Internet, puis recollez la ligne." "Check that this Proxmox has Internet access, then paste the line again.")" "$(bout 2)"
  if ! pveam list "$DEPOT" 2>/dev/null </dev/null | grep -qF "vztmpl/$MODELE "; then
    PRIS="$DEPOT:vztmpl/$MODELE"; pveam download "$DEPOT" "$MODELE" >"$JOURNAL" 2>&1 </dev/null || non "$(m "Debian n'a pas pu être téléchargé." "Debian could not be downloaded.")" "$(bout)"
  fi; fi

  m "2 sur 4 : la machine..." "2 of 4: the machine..."
  DEBUT=1; pct create "$ID" "$DEPOT:vztmpl/$MODELE" --hostname homelab --unprivileged 1 --features nesting=1,keyctl=1 --cores "$COEURS" --memory $MEMOIRE --swap 512 --rootfs "$OU:$DISQUE" --net0 "name=eth0,bridge=$RESEAU,ip=dhcp" --onboot 1 --tags "$MARQUE" --description "HomeLab: github.com/parsanet-fr/homelab-server" >"$JOURNAL" 2>&1 </dev/null || non "$(m "Proxmox a refusé de créer la machine." "Proxmox refused to create the machine.")" "$(bout)"
  pct start "$ID" >"$JOURNAL" 2>&1 </dev/null || non "$(m "La machine ne démarre pas." "The machine does not start.")" "$(bout)"
fi

case "$TYPE" in qemu|hote|lxc) [ -n "$DEJA$EXISTE" ] || { port; printf '\n'; m "HomeLab se met dans $(chez)..." "HomeLab goes in $(chez)..."; };; esac
if [ "$TYPE" = neuve ] || [ -n "$DEJA" ]; then
attend 60 'dedans sh -c "ip -4 -o addr show dev eth0 2>/dev/null | grep -q inet" 2>/dev/null' || non "$(m "La machine $ID n'a pas reçu d'adresse." "Machine $ID did not get an address.")" "$(m "Votre box doit en donner une aux appareils branchés sur « $RESEAU » (DHCP)." "Your router must give one to the devices on \"$RESEAU\" (DHCP).")"
if ! dedans sh -c 'docker info' >/dev/null 2>&1 && ! dedans sh -c 'command -v docker' >/dev/null 2>&1; then
  m "3 sur 4 : Docker, dans cette machine..." "3 of 4: Docker, in this machine..."
  attend 40 'dedans getent hosts download.docker.com >/dev/null 2>&1' || non "$(m "La machine $ID n'a pas accès à Internet." "Machine $ID has no Internet access.")" "$(m "Vérifiez le réseau « $RESEAU », puis recollez la ligne." "Check the \"$RESEAU\" network, then paste the line again.")"
  # The official Docker repository for Debian: docs.docker.com/engine/install/debian
  dedans sh -ec 'apt-get update -q; apt-get install -y -q ca-certificates curl; install -m 0755 -d /etc/apt/keyrings; curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc; chmod a+r /etc/apt/keyrings/docker.asc
    . /etc/os-release; printf "Types: deb\nURIs: https://download.docker.com/linux/debian\nSuites: %s\nComponents: stable\nArchitectures: %s\nSigned-By: /etc/apt/keyrings/docker.asc\n" "$VERSION_CODENAME" "$(dpkg --print-architecture)" >/etc/apt/sources.list.d/docker.sources
    apt-get update -q; apt-get install -y -q docker-ce docker-ce-cli containerd.io' >"$JOURNAL" 2>&1 || non "$(m "Docker n'a pas pu s'installer dans la machine $ID." "Docker could not be installed in machine $ID.")" "$(bout 4)"
fi
attend 30 'dedans docker info >"$JOURNAL" 2>&1' || non "$(m "Docker ne démarre pas dans la machine $ID." "Docker does not start in machine $ID.")" "$(bout)"

[ -z "$DEBUT" ] || m "4 sur 4 : HomeLab..." "4 of 4: HomeLab..."
fi
installe || non "$(case "$TYPE" in hote|qemu) m "HomeLab n'a pas pu s'installer dans $(chez)." "HomeLab could not be installed in $(chez).";; *) m "HomeLab n'a pas pu s'installer dans la machine $ID." "HomeLab could not be installed in machine $ID.";; esac)" "$(bout)"
DEBUT=; PRIS=
}
principal "$@"
