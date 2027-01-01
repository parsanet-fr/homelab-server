<p align="right"><a href="./README.md">Read in English</a></p>

<img src="./homelab-fr.png" width="100%" alt="HomeLab : vos serveurs, sur votre téléphone. 1. Installez-le ici, une ligne à coller. 2. Reliez vos machines, à l'adresse affichée. 3. Prenez votre téléphone, un code à scanner.">

## Installer HomeLab

Choisissez votre cas, puis collez la ligne. L'installation est gratuite, et à faire une seule fois.<br>
Vous avez les deux ? Prenez la ligne de Proxmox : elle trouve votre Docker.

### J'ai Docker

Dans le terminal de la machine Linux où tourne Docker :

```bash
curl -fsSL https://raw.githubusercontent.com/parsanet-fr/homelab-server/main/install.sh | LANGUE=fr sh
```

Le port 8099 est déjà pris ? HomeLab vous dit par quoi, et en propose un autre.

### J'ai Proxmox

Dans Proxmox, cliquez sur votre serveur, puis sur **Shell**.

<img src="./images/1-shell-fr.png" width="880" alt="La page de Proxmox. 1 : votre serveur, à gauche. 2 : le bouton Shell, en haut.">

Collez la ligne, puis appuyez sur Entrée :

```bash
curl -fsSL https://raw.githubusercontent.com/parsanet-fr/homelab-server/main/proxmox.sh | LANGUE=fr sh
```

HomeLab cherche le Docker que vous avez déjà dans vos machines, et se met dedans. Si vous en avez plusieurs, vous choisissez lequel.

Pas encore de Docker ? HomeLab propose de créer une petite machine, y installe Docker, puis se met dedans. La touche Entrée prend le choix conseillé.

<img src="./images/2-ligne-fr.png" width="880" alt="Le terminal. 1 : appuyez sur Entrée pour prendre le choix conseillé. 2 : ouvrez l'adresse affichée à la fin.">

## Ouvrez l'adresse affichée

Chez vous, sur le même réseau. HomeLab cherche vos machines et les montre.

<img src="./images/3-machines-fr.png" width="880" alt="La page de HomeLab : les machines trouvées, avec un bouton Relier à côté de chacune.">

Reliez chaque machine avec son mot de passe, une seule fois. Votre ordinateur entre déjà dans vos machines en SSH ? Une seule commande les relie toutes, sous Windows, Mac ou Linux.

Scannez ensuite le code avec votre téléphone.

<img src="./images/4-telephone-fr.png" width="880" alt="La page de HomeLab : le code à scanner avec le téléphone.">

L'adresse sert une fois, pendant une heure. Il vous en faut une autre ? Collez à nouveau la ligne d'installation : HomeLab se met à jour, garde vos réglages et affiche une adresse neuve.

## Trouver l'appli

L'appli arrive bientôt sur Google Play. Les versions iPhone, iPad et Mac viendront après. Elle est faite par Parsanet.

---

## Comment ça marche

HomeLab montre l'état de vos serveurs sur votre téléphone ou votre tablette, et vous permet d'agir dessus. HomeLab marche avec Docker et Proxmox VE. Tout tourne chez vous. Il n'y a ni compte ni cloud.

HomeLab a deux parties :

- **HomeLab Server**, installé par la ligne ci-dessus. Ce programme parle à l'appli par une liaison chiffrée, et place un petit agent sur chaque machine Docker.
- **L'appli HomeLab**, en français et en anglais : Android d'abord, puis iPhone, iPad et Mac.

Pour relier une autre machine plus tard, ouvrez le menu de l'appli, puis **Relier une machine**. Tapez une fois le mot de passe root d'un serveur Proxmox : HomeLab le relie, avec les machines Docker qu'il contient. Le mot de passe n'est jamais gardé. Si votre ordinateur entre déjà dans vos machines en SSH, collez plutôt une commande (Windows, Mac ou Linux), puis cochez celles que vous voulez. HomeLab ne crée aucune clé SSH.

### Votre machine n'apparaît pas ?

HomeLab regarde le réseau de la machine où il est installé. HomeLab ne voit pas une machine éteinte, une machine sur un autre réseau (un VLAN, par exemple), ni une machine derrière un pare-feu. Dans ce cas, tapez son adresse sur la même page.

### Options pour Docker

| Commande | Ce qu'elle fait |
|---|---|
| `sh install.sh --port 8100` | Prend un autre port (8099 d'habitude) |
| `sh install.sh --regarde` | HomeLab regarde cette machine sans pouvoir agir dessus |
| `sh install.sh --enlever` | Enlève HomeLab, garde ses réglages |
| `sh install.sh --enlever --tout` | Enlève aussi les réglages |
| `LANGUE=fr sh install.sh` | Messages en français |

### Options pour Proxmox

**Vous avez déjà Docker.** HomeLab regarde dans les machines allumées, et prend 600 Mo dans celle que vous choisissez. Proxmox ne peut regarder dans une machine virtuelle que si l'agent invité QEMU y tourne. Sinon, HomeLab vous donne la ligne à coller dans cette machine.

**Vous n'avez pas Docker.** La ligne crée un conteneur LXC non privilégié nommé `homelab` : Debian officielle, Docker, 1 ou 2 Go de mémoire, 8 Go sur le disque que vous choisissez, réseau `vmbr0`. Elle résume vos choix avant de commencer, et attend la touche Entrée. Si quelque chose échoue, ce qui était commencé est enlevé.

Vos services et vos autres machines ne changent pas.

| À la fin de la ligne | Ce que cela fait |
|---|---|
| `\| MACHINE=100 LANGUE=fr sh` | Met HomeLab dans le Docker de la machine 100, sans demander |
| `\| MACHINE=neuve LANGUE=fr sh` | Crée la petite machine, même si vous avez Docker |
| `\| OUI=1 LANGUE=fr sh` | Ne pose aucune question, prend les choix conseillés |
| `\| STOCKAGE=local-lvm LANGUE=fr sh` | Met la petite machine sur ce stockage |
| `\| MEMOIRE=2048 LANGUE=fr sh` | Donne 2 Go de mémoire à la petite machine, sans demander |
| `\| RESEAU=vmbr1 LANGUE=fr sh` | Prend un autre réseau pour la petite machine |
| `\| PORT=8100 LANGUE=fr sh` | Prend un autre port (8099 d'habitude) |

Pour enlever HomeLab de la petite machine, supprimez cette machine dans Proxmox. D'un Docker que vous aviez déjà, prenez `install.sh --enlever` (plus haut).

### Avec Docker Compose

```bash
curl -fsSLO https://raw.githubusercontent.com/parsanet-fr/homelab-server/main/docker-compose.yml
LANGUE=fr docker compose up -d
docker exec -t homelab-centre /appli/homelab dis bienvenue
```

L'agent se relie tout seul au serveur. La dernière commande affiche l'adresse à ouvrir. Le port 8099 est pris ? Mettez `PORT=8100` devant `docker compose`. Pour mettre à jour : `docker compose pull && LANGUE=fr docker compose up -d`.

## Ce que fait HomeLab

- **L'état de vos machines :** le processeur, la mémoire et le disque de chacune, avec en premier ce qui demande votre attention.
- **Les services Docker :** démarrer, arrêter, redémarrer, lire les dernières lignes du journal, et savoir à quoi sert un service.
- **Les mises à jour :** HomeLab sauvegarde vos données d'abord. Si la nouvelle version ne démarre pas, HomeLab remet l'ancienne. Les mises à jour peuvent se faire la nuit, à l'heure que vous choisissez.
- **Le https chez vous :** chaque service et chaque page Proxmox reçoit une adresse https qui marche sans Internet. L'appli HomeLab les ouvre sans rien installer. Pour les autres applis et appareils, HomeLab donne son certificat : une ligne à coller sous Windows, Mac ou Linux. Avec un nom à vous (DuckDNS, deSEC, Cloudflare, OVHcloud, Gandi), il n'y a rien à installer nulle part.
- **Les alertes :** sur le téléphone, sans les services Google, ou par Telegram, Discord ou ntfy.
- **Les disques :** HomeLab prévient quand un disque annonce qu'il va lâcher.
- **Les sauvegardes :** chaque jour, chaque semaine ou chaque mois, vers une autre machine, un disque ou un NAS. [Comment elles sont faites](#comment-homelab-sauvegarde).
- **Installer un service :** Jellyfin, Vaultwarden, Gitea, AdGuard Home, Home Assistant, n8n, Ollama et d'autres, dans Docker ou dans une machine Proxmox. HomeLab reprend le catalogue [Proxmox VE Helper-Scripts](https://community-scripts.org), et vous pouvez ajouter ceux de Portainer ou de CasaOS. Quand un service crée son premier mot de passe, HomeLab le retrouve et vous le montre.
- **Proxmox VE :** l'état des nœuds, des VM et des conteneurs, le démarrage et l'arrêt, les instantanés, la console et l'écran à distance. Vous sauvegardez une machine sur le disque de votre choix, puis vous la restaurez à côté de l'actuelle ou à sa place. Vous créez aussi une machine Debian avec Docker, et vous mettez Proxmox à jour. HomeLab travaille avec un jeton limité. Le mot de passe root sert une seule fois, pour créer ce jeton, et n'est jamais gardé. HomeLab ne peut supprimer que les machines qu'il a créées.
- **Le terminal :** taper une commande sur une machine Linux ou dans un conteneur.
- **Éteindre le soir :** un bouton arrête les services que vous choisissez. HomeLab peut les rallumer tout seul le matin.
- **Comprendre une panne :** HomeLab lit le journal à votre place, trouve la cause et ouvre le réglage à corriger. [Voir un exemple](#quand-un-service-tombe).
- **Le plan du réseau :** quelle adresse mène à quel service, à travers Nginx Proxy Manager, Traefik ou Caddy, et quand les certificats expirent.

## Quand un service tombe

HomeLab lit son journal et cherche la cause. Un exemple : votre robot d'alertes Telegram redémarre en boucle.

1. **Son journal** répète la même page d'aide à chaque redémarrage. Une seule ligne compte : `strconv.ParseFloat: parsing "mon_robot": invalid syntax`
2. **HomeLab la trouve et la traduit :** « Son réglage TELEGRAM_ADMIN attend un nombre. Il a reçu « mon_robot ». »
3. **Vous touchez « Corriger ce réglage ».** HomeLab essaie votre valeur. Si le service ne démarre pas, l'ancienne revient.

Vous ne savez pas quel nombre mettre ? Touchez « Demander à l'IA ». Elle reçoit la ligne trouvée, et répond par exemple : « Il attend l'ID de votre compte Telegram, pas le nom du robot. »

L'IA sert au diagnostic. Elle lit et répond, elle ne change rien. Sans elle, HomeLab trouve déjà les causes courantes : un port pris, un disque plein, un dossier interdit, un réglage faux.

Vous branchez celle que vous avez :

- **Chez vous :** Ollama, LM Studio, llama.cpp, vLLM, LocalAI, Jan, Unsloth, ou toute IA compatible avec OpenAI. Rien ne sort de votre maison.
- **Sur Internet :** OpenAI, OpenRouter, DeepSeek ou Anthropic, avec votre clé. HomeLab cache vos mots de passe avant l'envoi.

## Comment HomeLab sauvegarde

HomeLab n'invente pas son propre format. Il se sert de deux outils connus, que vous pouvez utiliser sans lui.

| | Services Docker | Machines Proxmox |
|---|---|---|
| Outil | [Restic](https://restic.net) | La sauvegarde de Proxmox (`vzdump`) |
| Ce qui est gardé | Les données et les réglages du service | La machine entière |
| Incrémental | Oui. Après la première fois, seul ce qui a changé prend de la place. | Seulement avec Proxmox Backup Server. Sinon, chaque sauvegarde est complète et compressée. |
| Chiffré | Oui | Selon votre stockage Proxmox |
| Pendant ce temps | Le service s'arrête un court moment, pour que ses données soient justes | La machine reste allumée |
| Combien sont gardées | 7 jours et 4 semaines, à changer si vous voulez | 7, à changer si vous voulez |
| Où | Une autre machine, un disque branché, un NAS | Un disque de Proxmox, un NAS, Proxmox Backup Server |

HomeLab relit chaque sauvegarde Docker après l'avoir faite. Chaque samedi, il en ouvre jusqu'à trois à part, pour vérifier que le service démarre vraiment avec. À côté des sauvegardes, un fichier texte explique comment les restaurer sans HomeLab.

## Sécurité

- L'appli et le serveur se mettent d'accord sur des clés avec X25519. Chaque demande est ensuite chiffrée avec AES-256-GCM et ne peut pas être rejouée.
- Chaque appareil a sa propre clé, gardée par Android Keystore ou le trousseau d'Apple. Un appareil perdu se retire depuis l'appli.
- Le serveur n'accepte que la vraie appli HomeLab, sur un vrai appareil. Il le vérifie quand vous reliez un téléphone.
- L'appli peut demander votre empreinte ou votre visage. Un ordinateur qui veut ouvrir la page de réglage attend votre accord sur le téléphone.
- L'agent a besoin de la prise de Docker (docker.sock) pour travailler. Prenez `--regarde` sur les machines où HomeLab ne doit jamais agir.

## Hors de chez vous

L'appli vous guide pour joindre vos serveurs de partout. Vous choisissez une façon :

- **Tailscale**, le plus facile : HomeLab l'installe, et rien ne change sur votre box.
- **WireGuard** : pas de compte, mais un port à ouvrir sur votre box.
- **Votre VPN**, si vous en avez déjà un.
- **Votre reverse proxy** : Nginx Proxy Manager, Traefik ou Caddy.

## Changer de serveur

Sur la page de réglage, **Sauvegarde de HomeLab** met tout ce que HomeLab sait dans un seul fichier, chiffré avec un mot de passe que vous choisissez. Reprenez ce fichier dans un HomeLab neuf : vos machines, vos téléphones et vos adresses reviennent.

Avec ce mot de passe, HomeLab garde aussi ses réglages tout seul, chaque nuit, à deux endroits : sur votre téléphone et sur une autre de vos machines.

## Ce qu'il faut

- Linux 64 bits (x86_64 ou arm64) avec Docker 20.10 ou plus récent, ou Proxmox VE 8 ou plus récent (x86_64)
- 600 Mo de place (8 Go pour la machine de Proxmox)
- Le port TCP 8099, ou celui que vous choisissez, joignable depuis votre téléphone, sur le réseau de la maison

## Licence

Propriétaire. Voir [LICENSE](./LICENSE).
