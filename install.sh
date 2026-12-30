#!/bin/sh
# Installs HomeLab Server, controlled from the HomeLab mobile app.
#   sh install.sh                 installs the server and the agent on this machine
#   (run it again to update)      settings, port and phones stay
#   sh install.sh --port 8100     uses another port
#   sh install.sh --regarde       HomeLab only watches this server and cannot act on it   (same as --view-only)
#   sh install.sh --enlever       removes HomeLab but keeps its settings                  (same as --remove)
#   sh install.sh --enlever --tout   removes the settings too                             (same as --remove --all)
#   LANGUE=fr sh install.sh       messages en français
set -u; PATH="$PATH:/usr/local/bin:/usr/sbin:/sbin:/usr/bin:/bin"
IMAGE="${IMAGE:-ghcr.io/parsanet-fr/homelab:latest}"; LIEN="${LIEN:-}"; AGIR="${AGIR:-oui}"; PORT="${PORT:-8099}"; FAIRE=installe; TOUT=
SOURCE="${SOURCE:-https://raw.githubusercontent.com/parsanet-fr/homelab-server/main}"
LANGUE="${LANGUE:-}"; [ -n "$LANGUE" ] || case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in fr*) LANGUE=fr;; *) LANGUE=en;; esac
# m "français" "English" : la phrase dans la bonne langue.
m() { if [ "$LANGUE" = fr ]; then printf '%s\n' "$1"; else printf '%s\n' "$2"; fi; }
dit() { m "$@"; }
non() { printf '\n%s\n' "$1"; shift; for l in "$@"; do printf '  %s\n' "$l"; done; exit 1; }
while [ $# -gt 0 ]; do case "$1" in --port) PORT="${2:-}"; [ $# -gt 1 ] && shift;; --regarde|--view-only) AGIR=non;; --enlever|--remove) FAIRE=enleve;; --tout|--all) TOUT=1;; *) dit "Option inconnue : « $1 »." "Unknown option: \"$1\"."; exit 2;; esac; shift; done

# RELANCE : la ligne à usage unique d'une machine à relier. Sans elle, c'est l'installation du serveur.
[ -z "${RELANCE:-}" ] || command -v docker >/dev/null 2>&1 || ! command -v pveversion >/dev/null 2>&1 || non "$(m "Cette machine est un Proxmox." "This machine is a Proxmox server.")" "$(m "Sur la page de HomeLab, tapez son adresse dans « Ajouter une machine » : HomeLab vous donnera la bonne ligne." "On the HomeLab page, type its address in \"Add a machine\": HomeLab will give you the right line.")"
command -v docker >/dev/null 2>&1 || ! command -v pveversion >/dev/null 2>&1 || non "$(m "Vous êtes dans Proxmox. HomeLab a une ligne faite pour Proxmox." "You are in Proxmox. HomeLab has a line made for Proxmox.")" "$(m "Collez plutôt celle-ci :" "Paste this one instead:")" "curl -fsSL $SOURCE/proxmox.sh | LANGUE=$LANGUE sh"
command -v docker >/dev/null 2>&1 || non "$(m "Docker n'est pas installé sur ce serveur." "Docker is not installed on this server.")" "$(m "HomeLab en a besoin. Installez Docker, puis relancez la commande :" "HomeLab needs it. Install Docker, then run the command again:")" "https://docs.docker.com/engine/install/"
if ! E=$(docker info -f '{{.ServerVersion}}|{{.Architecture}}|{{.DockerRootDir}}|{{.OSType}}|{{.OperatingSystem}}' 2>&1); then case "$E" in
  *ermission*) L="${RELANCE:-curl -fsSL $SOURCE/install.sh | sudo LANGUE=$LANGUE sh}"
    # Debian often comes without sudo: the person becomes root first, then pastes the same line.
    command -v sudo >/dev/null 2>&1 || non "$(m "Droits administrateur requis sur ce serveur." "Administrator rights are required on this server.")" "$(m "1. Tapez cette commande, puis le mot de passe de root :" "1. Type this command, then the root password:")" "su -" "$(m "2. Collez ensuite cette ligne :" "2. Then paste this line:")" "$(printf '%s' "$L" | sed 's/| sudo /| /')"
    non "$(m "Droits administrateur requis sur ce serveur." "Administrator rights are required on this server.")" "$(m "Collez plutôt cette ligne :" "Paste this line instead:")" "$L" ;;
  *) non "$(m "Docker est installé, mais ne répond pas." "Docker is installed but not responding.")" "$(m "Démarrez Docker (souvent : sudo systemctl start docker), puis relancez." "Start Docker (usually: sudo systemctl start docker), then try again.")" ;; esac; fi
E=$(printf '%s\n' "$E" | grep '|' | tail -1); VER=${E%%|*}; R=${E#*|}; ARCHI=${R%%|*}; R=${R#*|}; RACINE=${R%%|*}; R=${R#*|}; OS=${R%%|*}; BUREAU=${R#*|}
present() { docker container inspect "$1" >/dev/null 2>&1; }

if [ "$FAIRE" = enleve ]; then
  present homelab-centre || present homelab-agent || non "$(m "HomeLab n'est pas installé sur ce serveur." "HomeLab is not installed on this server.")"
  for c in homelab-porte homelab-tailscale homelab-wireguard homelab-agent homelab-centre; do present $c && docker rm -f $c >/dev/null && dit "Enlevé : $c" "Removed: $c"; done
  docker network rm homelab >/dev/null 2>&1
  if [ -n "$TOUT" ]; then for v in homelab-agent homelab-donnees homelab-tailscale; do docker volume rm $v >/dev/null 2>&1 && dit "Réglages effacés : $v" "Settings deleted: $v"; done; else dit "Vos réglages sont gardés. Pour les effacer aussi : --enlever --tout" "Your settings are kept. To delete them too: --remove --all"; fi
  dit "Vos services n'ont pas bougé." "Your services were not touched."; exit 0
fi

[ "$OS" = linux ] || non "$(m "HomeLab s'installe sur un Docker Linux." "HomeLab runs on Docker for Linux.")" "$(m "Système détecté : « $OS »." "Detected system: \"$OS\".")"
case "$ARCHI" in x86_64|amd64|aarch64|arm64) ;; *) non "$(m "Processeur non pris en charge : « $ARCHI »." "Unsupported processor: \"$ARCHI\".")" "$(m "HomeLab demande un système 64 bits (x86_64 ou arm64 / Raspberry Pi OS 64 bits)." "HomeLab needs a 64-bit system (x86_64 or arm64 / 64-bit Raspberry Pi OS).")" ;; esac
if [ -d /volume1 ] && [ ! -d "$RACINE" ]; then RACINE=/volume1; fi
case "$VER" in [0-9].*|1[0-9].*) non "$(m "Docker est trop ancien (version $VER)." "Docker is too old (version $VER).")" "$(m "HomeLab demande Docker 20.10 ou plus récent." "HomeLab needs Docker 20.10 or later.")" ;; esac
LIBRE=$(df -Pk "$RACINE" 2>/dev/null | awk 'NR==2{print int($4/1024)}'); [ -n "$LIBRE" ] || LIBRE=99999
[ "$LIBRE" -ge 600 ] || non "$(m "Il reste $LIBRE Mo sur le disque de Docker." "Only $LIBRE MB left on the Docker disk.")" "$(m "HomeLab en demande 600. Libérez de la place, puis relancez." "HomeLab needs 600. Free up some space, then try again.")"

telecharge() {
  if ! docker image inspect "$IMAGE" >/dev/null 2>&1 || [ "${IMAGE#homelab:}" = "$IMAGE" ]; then dit "Téléchargement de HomeLab..." "Downloading HomeLab..."; S=$(docker pull -q "$IMAGE" 2>&1) || docker image inspect "$IMAGE" >/dev/null 2>&1 || non "$(m "Le téléchargement a échoué." "The download failed.")" "$S" "$(m "Vérifiez la connexion Internet de ce serveur, puis relancez." "Check this server's Internet connection, then try again.")"; fi
}
attend() { k=0; while [ $k -lt "$1" ]; do eval "$2" && return 0; sleep 1; k=$((k+1)); done; return 1; }
FICHE=/etc/hostname; NOM=; [ -f "$FICHE" ] || { FICHE=/etc/hosts; NOM=$(hostname 2>/dev/null || uname -n); }
PERIME='ne marche plus|no longer works'
agent() {
  present homelab-agent && docker rm -f homelab-agent >/dev/null
  S=$(docker run -d --name homelab-agent --restart unless-stopped --pid host $1 -v /var/run/docker.sock:/var/run/docker.sock -v /proc:/hote/proc:ro -v "$FICHE":/hote/nom:ro ${NOM:+-e NOM="$NOM"} -v homelab-agent:/donnees -e LIEN="$LIEN" -e AGIR="$AGIR" -e LANGUE="$LANGUE" "$IMAGE" agent 2>&1) || non "$(m "Docker a refusé de lancer l'agent HomeLab." "Docker refused to start the HomeLab agent.")" "$S"
  attend 40 'docker logs homelab-agent 2>&1 | grep -qE "Relié au centre|Linked to the hub|$PERIME"' || non "$(m "L'agent est lancé mais n'arrive pas à joindre le serveur HomeLab." "The agent is running but cannot reach the HomeLab server.")" "$(docker logs --tail 1 homelab-agent 2>&1)" "$(m "Vérifiez que les deux machines sont sur le même réseau. Il réessaie tout seul." "Check that both machines are on the same network. It keeps trying on its own.")"
  docker logs homelab-agent 2>&1 | grep -qE "$PERIME" && { docker rm -f homelab-agent >/dev/null; non "$(m "Cette ligne a déjà servi ou a expiré." "This command was already used or has expired.")" "$(m "Pour en avoir une neuve, ouvrez la page web de HomeLab, ou « Relier une machine » dans le menu de l'application." "To get a new one, open the HomeLab web page, or “Link a machine” in the app menu.")"; }
  return 0
}

if [ -n "$LIEN" ]; then telecharge; agent ""; printf '\n'; dit "C'est fait. Ce serveur est maintenant relié à HomeLab." "Done. This server is now linked to HomeLab."; exit 0; fi

COULEUR="${COULEUR:-}"; [ -t 1 ] && COULEUR=1
dis() { docker exec -e LANGUE="$LANGUE" ${COULEUR:+-e COULEUR=1} homelab-centre /appli/homelab dis "$@"; }
de() { docker container inspect -f "$2" "$1" 2>/dev/null; }
env_de() { de "$1" '{{range .Config.Env}}{{println .}}{{end}}' | sed -n "s/^$2=//p" | head -1; }
# The line that shows a new address, as it must be pasted on this server.
VIEILLE=$(env_de homelab-centre LIGNE); LIGNE="${LIGNE:-$VIEILLE}"; [ -n "$LIGNE" ] || LIGNE="${SUDO_USER:+sudo }docker exec -t homelab-centre /appli/homelab dis bienvenue"
# Docker Desktop hides the home network: the address of this machine is read outside Docker.
MAISON=; case "$BUREAU" in *Desktop*) MAISON=$({ ipconfig getifaddr en0; ipconfig getifaddr en1; powershell.exe -NoProfile -Command '(Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway }).IPv4Address.IPAddress'; } 2>/dev/null </dev/null | tr -d '\r' | grep -E '^(10|172|192)\.[0-9]+\.[0-9]+\.[0-9]+$' | head -1);; esac
serveur() { docker run -d --name homelab-centre --restart unless-stopped --network homelab -p "$PORT:8099" -v homelab-donnees:/donnees -e IMAGE="$IMAGE" -e LANGUE="$LANGUE" -e LIGNE="$LIGNE" ${MAISON:+-e ADRESSE_MAISON="$MAISON"} "$IMAGE" centre 2>&1; }
# Replaces an installed HomeLab with the newer version. The old one is only removed once the new one answers. Settings, port and phones stay.
met_a_jour() {
  A=$(de homelab-centre '{{.Config.Image}}'); [ "${A%:*}" = "${IMAGE%:*}" ] || return 0
  if [ -n "$(de homelab-centre '{{index .Config.Labels "com.docker.compose.project"}}')" ]; then dit "Installé avec Docker Compose. Pour le mettre à jour : docker compose pull && docker compose up -d" "Installed with Docker Compose. To update it: docker compose pull && docker compose up -d"; return 0; fi
  telecharge; [ "$(docker image inspect -f '{{.Id}}' "$IMAGE" 2>/dev/null)" != "$(de homelab-centre '{{.Image}}')" ] || return 0
  dit "Mise à jour de HomeLab..." "Updating HomeLab..."
  P=$(de homelab-centre '{{(index (index .HostConfig.PortBindings "8099/tcp") 0).HostPort}}'); [ -z "$P" ] || PORT=$P
  docker network inspect homelab >/dev/null 2>&1 || docker network create homelab >/dev/null
  docker rm -f homelab-centre-avant >/dev/null 2>&1; docker stop homelab-centre >/dev/null 2>&1; docker rename homelab-centre homelab-centre-avant || non "$(m "La mise à jour n'a pas pu commencer." "The update could not start.")"
  if S=$(serveur) && attend 40 'dis code >/dev/null 2>&1'; then docker rm -f homelab-centre-avant >/dev/null
  else docker rm -f homelab-centre >/dev/null 2>&1; docker rename homelab-centre-avant homelab-centre; docker start homelab-centre >/dev/null; non "$(m "La nouvelle version n'a pas démarré. L'ancienne est revenue, rien n'est perdu." "The new version did not start. The previous one is back, nothing is lost.")" "$S"; fi
  if present homelab-agent; then LIEN=$(env_de homelab-agent LIEN); AGIR=$(env_de homelab-agent AGIR); agent "--network homelab"; fi
  dit "Mise à jour faite. Vos réglages et vos téléphones sont gardés." "Update done. Your settings and phones are kept."
}
if present homelab-centre; then
  met_a_jour; docker start homelab-centre homelab-agent >/dev/null 2>&1; attend 30 'dis code >/dev/null 2>&1' || non "$(m "HomeLab est installé, mais ne démarre pas." "HomeLab is installed but does not start.")" "$(docker logs --tail 2 homelab-centre 2>&1)"
  dit "HomeLab est déjà installé ici." "HomeLab is already installed here."; dis bienvenue; exit 0
fi
pris() { h=$(printf ':%04X ' "$1"); cat /proc/net/tcp /proc/net/tcp6 2>/dev/null | awk '$4=="0A"{print $2" "}' | grep -qi "$h"; }
case "$PORT" in ''|*[!0-9]*) non "$(m "Le port doit être un nombre, par exemple 8099." "The port must be a number, for example 8099.")";; esac
V=$PORT; while pris "$PORT"; do PORT=$((PORT+1)); [ "$PORT" -le $((V+20)) ] || non "$(m "Les ports $V à $PORT sont tous pris." "Ports $V to $PORT are all in use.")" "$(m "Choisissez-en un autre : --port 9000" "Choose another one: --port 9000")"; done
[ "$PORT" = "$V" ] || dit "Le port $V est déjà occupé. Utilisation du port $PORT." "Port $V is already in use. Using port $PORT."
telecharge; docker network inspect homelab >/dev/null 2>&1 || docker network create homelab >/dev/null
S=$(serveur) || { docker rm -f homelab-centre >/dev/null 2>&1; non "$(m "Docker a refusé de lancer le serveur HomeLab." "Docker refused to start the HomeLab server.")" "$S"; }
attend 40 'dis code >/dev/null 2>&1' || non "$(m "Le serveur HomeLab est lancé, mais ne répond pas." "The HomeLab server is running but not responding.")" "$(docker logs --tail 2 homelab-centre 2>&1)"
dit "Analyse initiale de cette machine..." "First look at this machine..."
D=; [ "$AGIR" = oui ] || D=--regarde; LIEN=$(dis agent $D --adresse http://homelab-centre:8099) || non "$(m "Impossible de relier l'agent local." "Could not link the local agent.")" "$LIEN"
agent "--network homelab"; attend 15 'dis adresse >/dev/null 2>&1'; dis bienvenue
