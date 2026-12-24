<div align="center">

<img src="assets/kali-logo.svg" width="96" alt="Kali Linux Logo" />

# Kali Linux "VM-Style" in Docker

**A full Kali Linux Rolling environment on Docker Desktop (WSL2) featuring the official XFCE desktop, real-time dynamic resizing over xRDP, OpenVPN support, and a pre-installed pentest toolkit — no VirtualBox required.**

![Kali Linux](https://img.shields.io/badge/Kali_Linux-Rolling-557C94?style=for-the-badge&logo=kalilinux&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![xRDP](https://img.shields.io/badge/xRDP-0.10.7_%2B_H.264-2B579A?style=for-the-badge&logo=windows&logoColor=white)
![Locale](https://img.shields.io/badge/PT--BR-ABNT2-009739?style=for-the-badge)
![VPN](https://img.shields.io/badge/OpenVPN-tun0-EA7E20?style=for-the-badge&logo=openvpn&logoColor=white)

</div>

---

## Table of Contents

- [About](#about)
- [Key Features](#key-features)
- [Repository Structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [How to Connect (Fullscreen & Dynamic Resizing)](#how-to-connect-fullscreen--dynamic-resizing)
- [Managing It Like a VM](#managing-it-like-a-vm)
- [Connecting to a VPN (.ovpn)](#connecting-to-a-vpn-ovpn)
- [Exposed Ports](#exposed-ports)
- [Included Tools & Wordlists](#included-tools--wordlists)
- [Services Without systemd](#services-without-systemd)
- [Installing Packages & Updating](#installing-packages--updating)
- [Limitations: Docker vs VM](#limitations-docker-vs-vm)
- [Troubleshooting](#troubleshooting)

---

## About

This repository provides a complete, reproducible Docker setup (`Dockerfile`, `docker-compose.yml`, entrypoint script, and RDP profile) to run a **full Kali Linux desktop** on Windows using **Docker Desktop + WSL2**, tailored for hands-on penetration testing labs (such as Desec Security, Hack The Box, TryHackMe, and CTFs).

> **Privacy:** Cloning this repository gives you only the configuration recipe. Your `.env` credentials, `/home/kali` files, VPN profiles (`.ovpn`), and notes inside `desec-workspace/` are ignored by `.gitignore` and never pushed to Git.

---

## Key Features

- **Full official desktop:** `kali-desktop-xfce`, `kali-themes`, and the categorized `kali-menu`, just like the official VM.
- **True dynamic resizing:** `xRDP 0.10.7` + `xorgxrdp` with `H.264` encoding, 32-bit color, and the `Abrir-Kali.bat` launcher using Microsoft's modern RDP client (`msrdc.exe`) — drag the window border or maximize and XFCE resizes in real time.
- **Bidirectional clipboard:** native copy/paste between Windows and Kali.
- **Localized defaults:** `America/Sao_Paulo` timezone, `pt_BR.UTF-8` locale, and **ABNT2** keyboard layout *(easily customizable in `Dockerfile` and `.env`)*.
- **VM-style persistence:** named Docker volume `kali_desec_home` mounted at `/home/kali`.
- **Shared folder:** `./desec-workspace` ↔ `/home/kali/Desktop/desec`.
- **Lab-ready networking:** `NET_ADMIN`, `NET_RAW`, `/dev/net/tun` (OpenVPN), non-root Wireshark packet capture, and `shm_size: 2gb` for Firefox and Burp Suite.
- **Optimized build:** split layers with BuildKit persistent APT cache mounts (`--mount=type=cache`).

---

## Repository Structure

```text
.
├── assets/
│   └── kali-logo.svg     # Official Kali Linux vector logo
├── Dockerfile            # Kali Rolling + XFCE + tools + xRDP + ABNT2 + PT-BR
├── docker-compose.yml    # Capabilities, /dev/net/tun, ports, shm_size, and volumes
├── entrypoint.sh         # Starts services without systemd (dbus, postgresql, xrdp)
├── .env.example          # Environment template (password, timezone, ports, PostgreSQL)
├── Abrir-Kali.bat        # Starts the container and launches Kali via msrdc.exe
├── Kali-Desec.rdp        # RDP profile (32-bit, dynamic resolution, clipboard)
├── kali.ico              # Multi-resolution Kali icon for Windows shortcuts
├── desec-workspace/      # Shared folder Windows <-> /home/kali/Desktop/desec
└── README.md             # Documentation
```

---

## Prerequisites

- **Windows 10/11** with **WSL2** enabled.
- **Docker Desktop** configured to use the WSL2 backend.
- Free disk space (~15–20 GB for the image, build cache, and persistent volume).

---

## Quick Start

### 1. Clone the repository and create `.env`

```powershell
git clone https://github.com/arthurfbr/kali-linux-docker-desktop.git
cd kali-linux-docker-desktop
copy .env.example .env
```

*(Optional)* Edit `.env` to change the default password (`KALI_PASSWORD=kali`), timezone, or ports.

### 2. Build the image and start the container

```powershell
docker compose up -d --build
```

> **Tip:** The first build downloads XFCE, `kali-linux-default`, `seclists`, and additional tools (~3.5 GB+). If your antivirus blocks offensive security packages during download (`HTTP 499`), see [Troubleshooting](#troubleshooting).

### 3. Monitor startup logs (optional)

```powershell
docker compose logs -f
```

Once you see `Iniciando servidor xRDP na porta 3389`, Kali is ready.

---

## How to Connect (Fullscreen & Dynamic Resizing)

### Recommended — 1-Click Launcher (`Abrir-Kali.bat`)

Double-click **`Abrir-Kali.bat`**. It:
1. Ensures the `kali-desec` container is running (`docker compose start`).
2. Launches `Kali-Desec.rdp` using Microsoft's modern RDP client (`C:\Program Files\WSL\msrdc.exe`) with **`dynamic resolution:i:1`** enabled.

Drag the window borders, maximize, or go fullscreen — the internal XFCE resolution adapts automatically with crisp 1:1 scaling.

> **Custom shortcut icon:** Right-click `Abrir-Kali.bat` → *Create shortcut* → *Properties* → *Change Icon* → select **`kali.ico`** from this folder, then move the shortcut to your Desktop.

### Manual Connection (`mstsc`)

1. Press `Win + R`, type `mstsc`, and hit **Enter**.
2. In **Computer**, enter **`localhost:3390`** *(port `3390` is used instead of `3389` to avoid Windows loopback errors)*.
3. Under **Display**, pick your resolution or **Full Screen**; under **Local Resources**, keep **Clipboard** checked.
4. Connect, accept the self-signed certificate warning, and log in:

| Field | Default Value |
| :--- | :--- |
| **Session** | `Xorg` |
| **username** | `kali` *(or `KALI_USER` in `.env`)* |
| **password** | `kali` *(or `KALI_PASSWORD` in `.env`)* |

---

## Managing It Like a VM

The named volume `kali_desec_home` acts as a **virtual disk** for `/home/kali` (keeping your files, Firefox bookmarks, terminal history, and Burp configs safe across restarts and container recreations).

| Action | Command | Effect |
| :--- | :--- | :--- |
| **Shut down** | `docker compose stop` | Gracefully stops services and preserves all data |
| **Start** | `docker compose start` | Boots in seconds with no rebuild |
| **Restart** | `docker compose restart` | Restarts services and graphical session |
| **Recreate (keep data)** | `docker compose up -d` | Applies `.env` or `docker-compose.yml` changes |
| **Remove container** | `docker compose down` | Removes the container while **preserving** `/home/kali` |
| **Factory reset** | `docker compose down -v` | ⚠️ Permanently deletes the `/home/kali` volume |

Quick terminal access (without opening the GUI):

```powershell
docker compose exec -u kali kali bash
```

---

## Connecting to a VPN (`.ovpn`)

1. Place your `.ovpn` file into `./desec-workspace` on Windows.
2. Inside the Kali terminal, connect via OpenVPN:

```bash
cd ~/Desktop/desec
sudo openvpn --config your-lab-vpn.ovpn
```

3. In another terminal tab (or `tmux`), verify that `tun0` is up:

```bash
ip a show tun0
```

4. Run network tools as usual:

```bash
sudo nmap -sS -O <TARGET_IP>
sudo tcpdump -i tun0
```

> **Note:** Do not connect the same `.ovpn` profile simultaneously on Windows and inside the container. Also, Windows Defender may quarantine scripts or exploits stored in `./desec-workspace` — keep sensitive payloads inside `/home/kali`.

---

## Exposed Ports

| Host Port | Container Port | Purpose | Scope |
| :--- | :--- | :--- | :--- |
| `3390` | `3389` | xRDP graphical access | `127.0.0.1` only (local & secure) |
| `4444` | `4444` | Reverse shells (Netcat / Metasploit) | Host |
| `8000` | `8000` | Quick HTTP server (`python3 -m http.server`) | Host |
| `8080` | `8080` | Proxy / Burp Suite / web apps | Host |
| `9001` | `9001` | Alternate listener | Host |

> While connected to a VPN (`tun0`), lab return traffic routes directly over the container's `tun0` interface and does not require exposing ports on the Windows host.

---

## Included Tools & Wordlists

| Category | Packages |
| :--- | :--- |
| **Desktop & Browser** | `kali-desktop-xfce`, `kali-themes`, `kali-menu`, `xfce4-terminal`, `firefox-esr` |
| **Default Pentest Suite** | `kali-linux-default` (`nmap`, `metasploit-framework`, `sqlmap`, `nikto`, `hydra`, `john`, `netexec`, `responder`, `mimikatz`, etc.) |
| **Additional Tools** | `burpsuite`, `wireshark`, `gobuster`, `ffuf`, `impacket-scripts`, `evil-winrm`, `proxychains4`, `gcc`, `mingw-w64`, `python3-pip`, `tmux`, `git`, `openvpn`, `postgresql` |
| **Wordlists** | `/usr/share/seclists/` and `/usr/share/wordlists/rockyou.txt` *(already extracted)* |

---

## Services Without `systemd`

Docker containers do not run `systemd` by default. `entrypoint.sh` handles startup and graceful shutdown automatically:
- **D-Bus** (required for XFCE and clipboard)
- **PostgreSQL** (controlled by `ENABLE_POSTGRES=true` in `.env`)
- **xRDP** (`xrdp-sesman` + `xrdp`) with `SIGTERM`/`SIGINT` traps for clean shutdowns

To initialize and use Metasploit with PostgreSQL:

```bash
sudo msfdb init
msfconsole
```

Use `service` instead of `systemctl` inside the container:

```bash
sudo service postgresql status
sudo service apache2 start
```

---

## Installing Packages & Updating

The `kali` user has passwordless `sudo`:

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install <package>
```

> **Persistence notes:**
> - Everything in `/home/kali` is **permanent** (`kali_desec_home` volume).
> - Packages installed via `apt` persist across `stop` / `start` / `restart`, but are lost if you run `docker compose down` and recreate the container. To make a package permanent, add it to the `Dockerfile` and rebuild with `docker compose up -d --build`.

---

## Limitations: Docker vs VM

1. **No `systemd` (`systemctl`):** use `sudo service <name> start/stop/status` instead.
2. **USB Wi-Fi adapters in monitor mode:** WSL2 does not offer simple USB passthrough for Wi-Fi cards (e.g., WPA cracking with `aircrack-ng`).
3. **Shared kernel:** the container shares the WSL2 Linux kernel rather than running a standalone Kali kernel.
4. **Local LAN / ARP discovery:** `arp-scan` and `netdiscover` work inside Docker/VPN networks, but cannot directly see your physical LAN due to WSL2 NAT.

---

## Troubleshooting

<details>
<summary><strong><code>499 Request has been forbidden by antivirus</code> during build</strong></summary>

Antivirus software with web inspection (such as Kaspersky) may block offensive packages from the Kali repositories (`mimikatz`, `netexec`, `responder`, `nikto`, `webshells`, etc.).
- Temporarily pause web protection while running `docker compose up -d --build`.
- Thanks to BuildKit APT cache mounts in the `Dockerfile`, retrying resumes without re-downloading previously fetched packages.
- Once `#21 exporting layers` begins, you can safely re-enable your antivirus.

</details>

<details>
<summary><strong>"Already have a console session in progress" error in <code>mstsc.exe</code></strong></summary>

Windows' RDP client blocks loopback connections to `localhost:3389`. That is why this project maps xRDP to **`localhost:3390`** (`RDP_PORT=3390` in `.env`).

</details>

<details>
<summary><strong>Resolution does not resize when dragging the window border</strong></summary>

Use **`Abrir-Kali.bat`** (which launches `msrdc.exe` with native `dynamic resolution:i:1` support). The legacy `mstsc.exe` client does not send live resize events when dragging window borders.

</details>

<details>
<summary><strong>Keyboard layout switched back to US</strong></summary>

Run inside the Kali terminal:

```bash
setxkbmap -model abnt2 -layout br
```

</details>

---

<div align="center">

Happy hacking and good luck with your labs!

</div>
