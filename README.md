<p align="right"><a href="./README.fr.md">Lire en français</a></p>

<img src="./homelab-en.png" width="100%" alt="HomeLab: your servers, on your phone. 1. Install it here, one line to paste. 2. Connect your machines, at the address shown. 3. Pick up your phone, one code to scan.">

## Install HomeLab

Pick your case, then paste the line. Installing is free, and you do it only once.<br>
You have both? Use the Proxmox line: it finds your Docker.

### I have Docker

In the terminal of the Linux machine where Docker runs:

```bash
curl -fsSL https://raw.githubusercontent.com/parsanet-fr/homelab-server/main/install.sh | sh
```

Port 8099 is already taken? HomeLab tells you by what, and offers another one.

### I have Proxmox

In Proxmox, click your server, then **Shell**.

<img src="./images/1-shell-en.png" width="880" alt="The Proxmox page. 1: your server, on the left. 2: the Shell button, at the top.">

Paste the line, then press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/parsanet-fr/homelab-server/main/proxmox.sh | sh
```

HomeLab looks for the Docker you already have in your machines, and goes in it. If you have several, you choose which one.

No Docker yet? HomeLab offers to create a small machine, installs Docker in it, then goes in it. The Enter key takes the advised choice.

<img src="./images/2-ligne-en.png" width="880" alt="The terminal. 1: press Enter to take the advised choice. 2: open the address shown at the end.">

## Open the address shown

At home, on the same network. HomeLab looks for your machines and lists them.

<img src="./images/3-machines-en.png" width="880" alt="The HomeLab page: the machines it found, with a Connect button next to each one.">

Connect each machine with its password, only once. Your computer already reaches your machines over SSH? One command connects them all, on Windows, Mac or Linux.

Then scan the code with your phone.

<img src="./images/4-telephone-en.png" width="880" alt="The HomeLab page: the code to scan with the phone.">

The address works once, for one hour. Need a new one? Paste the installation line again: HomeLab updates itself, keeps your settings and shows a new address.

## Get the app

The app is coming soon on Google Play. The iPhone, iPad and Mac versions will follow. It is made by Parsanet.

---

## How it works

HomeLab shows the state of your home servers on your phone or tablet, and lets you act on them. It works with Docker and Proxmox VE. Everything runs on your own hardware. There is no account and no cloud.

It comes in two parts:

- **HomeLab Server**, installed by the line above. It talks to the app over an encrypted API and runs a small agent on each Docker machine.
- **The HomeLab app**, in English and French: Android first, then iPhone, iPad and Mac.

To connect another machine later, open the menu in the app, then **Link a machine**. Type the root password of a Proxmox server once: HomeLab connects it, along with the Docker machines inside it. The password is never saved. If your computer already reaches your machines over SSH, paste one command instead (Windows, Mac or Linux) and tick the ones you want. HomeLab creates no SSH key.

### Your machine does not show up?

HomeLab looks at the network of the machine it runs on. It does not see a machine that is off, one on another network (a VLAN, for example), or one behind a firewall. In that case, type its address on the same page.

### Docker options

| Command | What it does |
|---|---|
| `sh install.sh --port 8100` | Uses another port (8099 by default) |
| `sh install.sh --view-only` | HomeLab watches this machine and cannot act on it |
| `sh install.sh --remove` | Removes HomeLab, keeps its settings |
| `sh install.sh --remove --all` | Removes the settings too |
| `LANGUE=fr sh install.sh` | Messages in French |

### Proxmox options

**You already have Docker.** HomeLab looks in the machines that are on, and takes 600 MB in the one you choose. Proxmox can look inside a virtual machine only if the QEMU guest agent runs in it. Otherwise, HomeLab gives you the line to paste in that machine.

**You do not have Docker.** The line creates an unprivileged LXC container named `homelab`: official Debian, Docker, 1 or 2 GB of memory, 8 GB on the disk you choose, network `vmbr0`. It sums up your choices before it starts, and waits for Enter. If something fails, what it started is removed.

Your services and your other machines do not change.

| At the end of the line | What it does |
|---|---|
| `\| MACHINE=100 sh` | Puts HomeLab in the Docker of machine 100, without asking |
| `\| MACHINE=new sh` | Creates the small machine, even if you have Docker |
| `\| OUI=1 sh` | Asks nothing, takes the advised choices |
| `\| STOCKAGE=local-lvm sh` | Puts the small machine on this storage |
| `\| MEMOIRE=2048 sh` | Gives the small machine 2 GB of memory, without asking |
| `\| RESEAU=vmbr1 sh` | Uses another network for the small machine |
| `\| PORT=8100 sh` | Uses another port (8099 by default) |

To remove HomeLab from the small machine, remove that machine in Proxmox. From a Docker you already had, use `install.sh --remove` (above).

### With Docker Compose

```bash
curl -fsSLO https://raw.githubusercontent.com/parsanet-fr/homelab-server/main/docker-compose.yml
docker compose up -d
docker exec -t homelab-centre /appli/homelab dis bienvenue
```

The agent links itself to the server. The last command shows the address to open. Port 8099 is taken? Put `PORT=8100` in front of `docker compose`. To update, run `docker compose pull && docker compose up -d`.

## What it does

- **State of your machines:** processor, memory and disk of each one, with what needs your attention first.
- **Docker services:** start, stop, restart, read the recent log lines, and see what a service is for.
- **Updates:** HomeLab backs up your data first. If the new version does not start, HomeLab brings the previous one back. You can let them run at night, at the time you choose.
- **Https at home:** each service and each Proxmox page gets an https address that works without Internet. The HomeLab app opens them with nothing to install. For other apps and computers, HomeLab gives you its certificate: one line to paste on Windows, Mac or Linux. With a name of your own (DuckDNS, deSEC, Cloudflare, OVHcloud, Gandi), nothing to install anywhere.
- **Alerts:** on the phone, without Google services, or through Telegram, Discord or ntfy.
- **Disks:** HomeLab warns you when a disk reports that it is about to fail.
- **Backups:** every day, every week or every month, to another machine, a disk or a NAS. [How they are made](#how-homelab-backs-up).
- **Install a service:** Jellyfin, Vaultwarden, Gitea, AdGuard Home, Home Assistant, n8n, Ollama and others, in Docker or in a Proxmox machine. HomeLab includes the [Proxmox VE Helper-Scripts](https://community-scripts.org) catalog, and you can add Portainer or CasaOS catalogs. When a service creates its first password, HomeLab finds it and shows it to you.
- **Proxmox VE:** state of nodes, VMs and containers, start and stop, snapshots, console and remote screen. Back up a machine to the disk you choose, then restore it next to the current one or in its place. You can also create a Debian machine with Docker, and update Proxmox. HomeLab works with a limited token. The root password is only used once, to create that token, and is never saved. It can only delete the machines it created.
- **Terminal:** run a command on a Linux machine or inside a container.
- **Off at night:** one button stops the services you choose. HomeLab can start them again on its own in the morning.
- **Understand a failure:** HomeLab reads the log for you, finds the cause and opens the setting to fix. [See an example](#when-a-service-breaks).
- **Network map:** which address leads to which service, through Nginx Proxy Manager, Traefik or Caddy, and when certificates expire.

## When a service breaks

HomeLab reads its log and looks for the cause. An example: your Telegram alert bot keeps restarting.

1. **Its log** repeats the same help page at every restart. Only one line matters: `strconv.ParseFloat: parsing "my_bot": invalid syntax`
2. **HomeLab finds it and translates it:** "Its setting TELEGRAM_ADMIN expects a number. It got "my_bot"."
3. **You tap "Fix this setting".** HomeLab tries your value. If the service does not start, the old one comes back.

Not sure which number to use? Tap "Ask the AI". It gets the line that was found, and answers for example: "It expects the ID of your Telegram account, not the name of the bot."

The AI is there for diagnosis. It reads and answers, it changes nothing. Without it, HomeLab already finds the common causes: a port in use, a full disk, a folder it cannot open, a wrong setting.

You plug in the one you have:

- **At home:** Ollama, LM Studio, llama.cpp, vLLM, LocalAI, Jan, Unsloth, or any OpenAI-compatible AI. Nothing leaves your home.
- **On the Internet:** OpenAI, OpenRouter, DeepSeek or Anthropic, with your key. HomeLab hides your passwords before sending.

## How HomeLab backs up

HomeLab doesn't invent its own format. It relies on two well-known tools that you can use without it.

| | Docker services | Proxmox machines |
|---|---|---|
| Tool | [Restic](https://restic.net) | Proxmox's own backup (`vzdump`) |
| What is kept | The service's data and settings | The whole machine |
| Incremental | Yes. After the first time, only what changed takes space. | Only with Proxmox Backup Server. Otherwise every backup is full and compressed. |
| Encrypted | Yes | Depends on your Proxmox storage |
| Meanwhile | The service stops for a short moment, so its data is consistent | The machine stays on |
| How many are kept | 7 days and 4 weeks, you can change it | 7, you can change it |
| Where | Another machine, a connected disk, a NAS | A Proxmox disk, a NAS, Proxmox Backup Server |

HomeLab reads each Docker backup again after making it. Every Saturday, it opens up to three of them separately, to check that the service really starts with them. Next to the backups, a text file explains how to restore them without HomeLab.

## Security

- The app and the server agree on keys with X25519. Every request is then encrypted with AES-256-GCM and protected against replay.
- Each device has its own key, kept in Android Keystore or Apple Keychain. You can remove a lost device from the app.
- The server only accepts the genuine HomeLab app, on a real device. It checks this when you connect a phone.
- The app can ask for your fingerprint or face. A computer that wants to open the setup page waits for your approval on the phone.
- The agent needs the Docker socket to do its work. Use `--view-only` on machines where HomeLab should never act.

## Away from home

The app guides you to reach your servers from anywhere. You choose one way:

- **Tailscale**, the easiest: HomeLab installs it, and nothing changes on your router.
- **WireGuard**: no account, but one port to open on your router.
- **Your VPN**, if you already have one.
- **Your reverse proxy**: Nginx Proxy Manager, Traefik or Caddy.

## Move to another server

On the setup page, **HomeLab backup** saves everything HomeLab knows in one file, encrypted with a password you choose. Restore it on a new HomeLab: your machines, phones and addresses come back.

With that password, HomeLab also saves its settings on its own, every night, in two places: on your phone and on another of your machines.

## Requirements

- 64-bit Linux (x86_64 or arm64) with Docker Engine 20.10 or later, or Proxmox VE 8 or later (x86_64)
- 600 MB of free space (8 GB for the Proxmox machine)
- TCP port 8099, or the one you choose, reachable from your phone, on your home network

## License

Proprietary. See [LICENSE](./LICENSE).
