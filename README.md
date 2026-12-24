<div align="center">

# 🐉 Kali Linux "VM-Style" em Docker

**Ambiente completo de Kali Linux Rolling em Docker Desktop (WSL2) com desktop XFCE oficial, acesso gráfico com redimensionamento dinâmico real, OpenVPN e arsenal de pentest — sem precisar de VirtualBox.**

![Kali Linux](https://img.shields.io/badge/Kali_Linux-Rolling-557C94?style=for-the-badge&logo=kalilinux&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![xRDP](https://img.shields.io/badge/xRDP-0.10.7_%2B_H.264-2B579A?style=for-the-badge&logo=windows&logoColor=white)
![Locale](https://img.shields.io/badge/PT--BR-ABNT2-009739?style=for-the-badge)
![VPN](https://img.shields.io/badge/OpenVPN-tun0-EA7E20?style=for-the-badge&logo=openvpn&logoColor=white)

</div>

---

## Sumário

- [Sobre o Projeto](#sobre-o-projeto)
- [Recursos Principais](#recursos-principais)
- [Estrutura do Repositório](#estrutura-do-repositório)
- [Pré-requisitos](#pré-requisitos)
- [Instalação Rápida](#instalação-rápida)
- [Como Conectar (Tela Cheia e Redimensionamento Dinâmico)](#como-conectar-tela-cheia-e-redimensionamento-dinâmico)
- [Gerenciando como uma VM](#gerenciando-como-uma-vm)
- [VPN da Desec Security (.ovpn)](#vpn-da-desec-security-ovpn)
- [Portas Expostas](#portas-expostas)
- [Ferramentas e Wordlists](#ferramentas-e-wordlists)
- [Serviços sem systemd](#serviços-sem-systemd)
- [Instalar Pacotes e Atualizar](#instalar-pacotes-e-atualizar)
- [Limitações: Docker vs VM](#limitações-docker-vs-vm)
- [Solução de Problemas](#solução-de-problemas)

---

## Sobre o Projeto

Este repositório fornece toda a receita (`Dockerfile`, `docker-compose.yml`, scripts e perfil RDP) para subir um **Kali Linux completo** no Windows usando **Docker Desktop + WSL2**, focado nos laboratórios práticos de **Pentest da Desec Security**.

> **Privacidade:** ao clonar este repositório, você recebe apenas os arquivos de configuração. Senhas (`.env`), arquivos pessoais (`/home/kali`), VPNs (`.ovpn`) e anotações (`desec-workspace/`) **nunca** vão para o Git.

---

## Recursos Principais

- **Desktop oficial completo:** `kali-desktop-xfce`, `kali-themes` e `kali-menu` categorizado por área de pentest, igual ao da VM oficial.
- **Redimensionamento dinâmico real:** `xRDP 0.10.7` + `xorgxrdp` com aceleração `H.264`, cor 32-bit e launcher `Abrir-Kali.bat` usando o cliente moderno da Microsoft (`msrdc.exe`) — arraste a borda da janela ou maximize e a resolução do XFCE acompanha na hora.
- **Clipboard bidirecional:** copiar e colar nativo entre Windows e Kali.
- **Localização PT-BR:** fuso `America/Sao_Paulo`, locale `pt_BR.UTF-8` e teclado **ABNT2**.
- **Persistência "estilo disco virtual":** volume nomeado `kali_desec_home` montado em `/home/kali`.
- **Pasta compartilhada:** `./desec-workspace` ↔ `/home/kali/Desktop/desec`.
- **Pronto para laboratórios:** `NET_ADMIN`, `NET_RAW`, `/dev/net/tun` (OpenVPN), captura Wireshark sem `root` e `shm_size: 2gb`.
- **Build otimizado:** camadas divididas com cache persistente de pacotes `.deb` no BuildKit (`--mount=type=cache`).

---

## Estrutura do Repositório

```text
.
├── Dockerfile            # Imagem Kali Rolling + XFCE + ferramentas + xRDP + ABNT2 + PT-BR
├── docker-compose.yml    # Capabilities, /dev/net/tun, portas, shm_size e volumes
├── entrypoint.sh         # Inicializa serviços sem systemd (dbus, postgresql, xrdp)
├── .env.example          # Modelo de configuração (senha, timezone, portas, PostgreSQL)
├── Abrir-Kali.bat        # Liga o container e abre o Kali com redimensionamento dinâmico (msrdc)
├── Kali-Desec.rdp        # Perfil RDP (32-bit, dynamic resolution, clipboard)
├── kali.ico              # Ícone oficial do Kali multi-resolução para atalhos no Windows
├── desec-workspace/      # Pasta compartilhada Windows <-> /home/kali/Desktop/desec
└── README.md             # Documentação
```

---

## Pré-requisitos

- **Windows 10/11** com **WSL2** ativado.
- **Docker Desktop** configurado para usar o backend WSL2.
- Espaço livre em disco (~15–20 GB para imagem, cache de build e volume).

---

## Instalação Rápida

### 1. Clone o repositório e crie o `.env`

```powershell
git clone https://github.com/arthurfbr/kali-linux-docker-desktop.git
cd kali-linux-docker-desktop
copy .env.example .env
```

*(Opcional)* Edite o `.env` para trocar a senha padrão (`KALI_PASSWORD=kali`) ou as portas.

### 2. Construa a imagem e suba o container

```powershell
docker compose up -d --build
```

> **Dica:** o primeiro build baixa o desktop XFCE, `kali-linux-default`, `seclists` e ferramentas (~3,5 GB+). Se o seu antivírus web bloquear pacotes ofensivos (erro `HTTP 499`), veja a seção [Solução de Problemas](#solução-de-problemas).

### 3. Acompanhe o boot (opcional)

```powershell
docker compose logs -f
```

Quando aparecer `Iniciando servidor xRDP na porta 3389`, o Kali está pronto.

---

## Como Conectar (Tela Cheia e Redimensionamento Dinâmico)

### Opção recomendada — 1 clique (`Abrir-Kali.bat`)

Dê dois cliques em **`Abrir-Kali.bat`**. Ele:
1. Garante que o container `kali-desec` esteja ligado (`docker compose start`).
2. Abre o perfil `Kali-Desec.rdp` com o cliente moderno da Microsoft (`C:\Program Files\WSL\msrdc.exe`), ativando **`dynamic resolution:i:1`**.

Arraste as bordas da janela, maximize ou entre em tela cheia — a resolução interna do Kali se ajusta automaticamente.

> **Dica de ícone:** clique com o botão direito em `Abrir-Kali.bat` → *Criar atalho* → *Propriedades* → *Alterar Ícone* → selecione o arquivo **`kali.ico`** da pasta e mova o atalho para a sua Área de Trabalho.

### Opção manual (`mstsc`)

1. Pressione `Win + R`, digite `mstsc` e pressione **Enter**.
2. Em **Computador**, digite **`localhost:3390`** *(não use `3389`, pois o Windows bloqueia loopback nessa porta)*.
3. Em **Exibição**, escolha a resolução ou **Tela inteira**; em **Recursos Locais**, deixe **Área de transferência** marcada.
4. Conecte, aceite o aviso de certificado local e faça login:

| Campo | Valor padrão |
| :--- | :--- |
| **Session** | `Xorg` |
| **username** | `kali` *(ou `KALI_USER` no `.env`)* |
| **password** | `kali` *(ou `KALI_PASSWORD` no `.env`)* |

---

## Gerenciando como uma VM

O volume `kali_desec_home` funciona como o **disco virtual** de `/home/kali` (arquivos, favoritos do Firefox, histórico do terminal e configs do Burp ficam salvos).

| Ação | Comando | Efeito |
| :--- | :--- | :--- |
| **Desligar** | `docker compose stop` | Encerra serviços com shutdown limpo e preserva tudo |
| **Religar** | `docker compose start` | Sobe em segundos, sem rebuild |
| **Reiniciar** | `docker compose restart` | Reinicia serviços e sessão gráfica |
| **Recriar (mantendo dados)** | `docker compose up -d` | Aplica alterações do `.env` ou `docker-compose.yml` |
| **Remover container** | `docker compose down` | Remove o container, mas **preserva** `/home/kali` |
| **Reset de fábrica** | `docker compose down -v` | ⚠️ Apaga permanentemente o volume `/home/kali` |

Acesso rápido por terminal (sem interface gráfica):

```powershell
docker compose exec -u kali kali bash
```

---

## VPN da Desec Security (`.ovpn`)

1. Coloque seu arquivo `.ovpn` dentro da pasta `./desec-workspace` no Windows.
2. No terminal do Kali, conecte:

```bash
cd ~/Desktop/desec
sudo openvpn --config seu-arquivo-desec.ovpn
```

3. Em outra aba do terminal (ou no `tmux`), confirme a interface `tun0`:

```bash
ip a show tun0
```

4. Teste as ferramentas de rede:

```bash
sudo nmap -sS -O <IP_ALVO>
sudo tcpdump -i tun0
```

> **Atenção:** não conecte o mesmo `.ovpn` no Windows e no container ao mesmo tempo. Além disso, o Windows Defender pode colocar em quarentena exploits/payloads salvos em `./desec-workspace` — prefira guardá-los dentro de `/home/kali`.

---

## Portas Expostas

| Porta no Host | Porta no Container | Uso | Escopo |
| :--- | :--- | :--- | :--- |
| `3390` | `3389` | Acesso gráfico xRDP | Apenas `127.0.0.1` (seguro) |
| `4444` | `4444` | Reverse shells (Netcat / Metasploit) | Host |
| `8000` | `8000` | Servidor HTTP (`python3 -m http.server`) | Host |
| `8080` | `8080` | Proxy / Burp Suite / apps web | Host |
| `9001` | `9001` | Listener alternativo | Host |

> Quando conectado à VPN (`tun0`), o tráfego de retorno dos labs chega direto pela interface `tun0` do container e não depende de mapear portas no Windows.

---

## Ferramentas e Wordlists

| Categoria | Incluído |
| :--- | :--- |
| **Desktop & Navegador** | `kali-desktop-xfce`, `kali-themes`, `kali-menu`, `xfce4-terminal`, `firefox-esr` |
| **Pentest Base** | `kali-linux-default` (`nmap`, `metasploit-framework`, `sqlmap`, `nikto`, `hydra`, `john`, `netexec`, `responder`, `mimikatz`, etc.) |
| **Extras configurados** | `burpsuite`, `wireshark`, `gobuster`, `ffuf`, `impacket-scripts`, `evil-winrm`, `proxychains4`, `gcc`, `mingw-w64`, `python3-pip`, `tmux`, `git`, `openvpn`, `postgresql` |
| **Wordlists** | `/usr/share/seclists/` e `/usr/share/wordlists/rockyou.txt` *(já descompactado)* |

---

## Serviços sem `systemd`

Containers Docker não executam `systemd`. O `entrypoint.sh` gerencia automaticamente:
- **D-Bus** (essencial para o XFCE e área de transferência)
- **PostgreSQL** (controlado por `ENABLE_POSTGRES=true` no `.env`)
- **xRDP** (`xrdp-sesman` + `xrdp`) com tratamento de `SIGTERM`/`SIGINT` para desligamento limpo

Para usar o Metasploit com banco de dados:

```bash
sudo msfdb init
msfconsole
```

Para gerenciar outros serviços dentro do Kali, use `service` em vez de `systemctl`:

```bash
sudo service postgresql status
sudo service apache2 start
```

---

## Instalar Pacotes e Atualizar

O usuário `kali` possui `sudo` sem senha:

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install <pacote>
```

> **Persistência:**
> - Tudo em `/home/kali` é **permanente** (volume `kali_desec_home`).
> - Pacotes instalados via `apt` sobrevivem a `stop` / `start` / `restart`, mas somem se o container for recriado (`docker compose down` + `up`). Para fixá-los permanentemente, adicione-os ao `Dockerfile` e rode `docker compose up -d --build`.

---

## Limitações: Docker vs VM

1. **Sem `systemd` (`systemctl`):** use `sudo service <nome> start/stop/status`.
2. **Wi-Fi USB em modo monitor:** o WSL2 não oferece passthrough USB simples para placas Wi-Fi (ex: ataques WPA com `aircrack-ng`).
3. **Kernel compartilhado:** o container usa o kernel do WSL2, não um kernel Kali próprio.
4. **Rede local / ARP:** `arp-scan` e `netdiscover` operam na rede virtual do Docker/VPN, mas não enxergam diretamente a rede física do Windows devido ao NAT do WSL2.

---

## Solução de Problemas

<details>
<summary><strong>Erro <code>499 Request has been forbidden by antivirus</code> durante o build</strong></summary>

Antivírus com inspeção web (como o Kaspersky) podem bloquear o download de pacotes ofensivos do repositório do Kali (`mimikatz`, `netexec`, `responder`, `nikto`, `webshells`, etc.).
- Pause temporariamente a proteção web apenas durante o `docker compose up -d --build`.
- Graças ao cache do BuildKit no `Dockerfile`, o build retoma de onde parou sem baixar novamente o que já foi obtido.
- Assim que aparecer `#21 exporting layers`, você já pode reativar o antivírus imediatamente.

</details>

<details>
<summary><strong>Erro "já tem uma sessão de console em andamento" no <code>mstsc.exe</code></strong></summary>

O cliente RDP do Windows bloqueia conexões para `localhost:3389` por loopback. Por isso este projeto já mapeia o xRDP para **`localhost:3390`** (`RDP_PORT=3390` no `.env`).

</details>

<details>
<summary><strong>A janela não redimensiona a resolução ao arrastar a borda</strong></summary>

Use o **`Abrir-Kali.bat`** (que abre via `msrdc.exe` com suporte real a `dynamic resolution:i:1`). O `mstsc.exe` antigo não envia redimensionamento dinâmico ao arrastar a janela.

</details>

<details>
<summary><strong>Teclado voltou para layout US</strong></summary>

Execute no terminal do Kali:

```bash
setxkbmap -model abnt2 -layout br
```

</details>

---

<div align="center">

Bons estudos e bom pentest! 🛡️

</div>
