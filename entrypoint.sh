#!/usr/bin/env bash
set -e

KALI_USER="${KALI_USER:-kali}"
KALI_PASSWORD="${KALI_PASSWORD:-kali}"
KALI_HOME="/home/${KALI_USER}"
TZ="${TZ:-America/Sao_Paulo}"
ENABLE_POSTGRES="${ENABLE_POSTGRES:-true}"
INIT_MSFDB="${INIT_MSFDB:-false}"

log() {
    echo "[kali-entrypoint] $*"
}

# 1. Garantir timezone conforme variável de ambiente
if [ -f "/usr/share/zoneinfo/${TZ}" ]; then
    ln -snf "/usr/share/zoneinfo/${TZ}" /etc/localtime
    echo "${TZ}" > /etc/timezone
fi

# 2. Atualizar senha do usuário Kali conforme .env (se o usuário existir)
if id "${KALI_USER}" >/dev/null 2>&1; then
    echo "${KALI_USER}:${KALI_PASSWORD}" | chpasswd
    log "Senha do usuário '${KALI_USER}' sincronizada."
fi

# 3. Inicializar arquivos essenciais no volume persistente /home/kali (idempotente)
mkdir -p "${KALI_HOME}/Desktop/workspace" "${KALI_HOME}/.config/autostart"

if [ ! -f "${KALI_HOME}/.xsession" ]; then
    cp /etc/skel/.xsession "${KALI_HOME}/.xsession"
    chmod +x "${KALI_HOME}/.xsession"
    chown "${KALI_USER}:${KALI_USER}" "${KALI_HOME}/.xsession"
    log "Arquivo .xsession criado em ${KALI_HOME}."
fi

if [ ! -f "${KALI_HOME}/.config/autostart/abnt2-keyboard.desktop" ]; then
    cp /etc/skel/.config/autostart/abnt2-keyboard.desktop "${KALI_HOME}/.config/autostart/abnt2-keyboard.desktop"
    chown "${KALI_USER}:${KALI_USER}" "${KALI_HOME}/.config/autostart/abnt2-keyboard.desktop"
    log "Autostart de teclado ABNT2 configurado."
fi

# Ajusta ownership apenas do que precisa (evita chown lento sobre a pasta compartilhada do Windows)
if [ -d "${KALI_HOME}" ] && [ "$(stat -c '%U' "${KALI_HOME}")" != "${KALI_USER}" ]; then
    chown "${KALI_USER}:${KALI_USER}" "${KALI_HOME}"
fi
if [ -d "${KALI_HOME}/Desktop" ] && [ "$(stat -c '%U' "${KALI_HOME}/Desktop")" != "${KALI_USER}" ]; then
    chown "${KALI_USER}:${KALI_USER}" "${KALI_HOME}/Desktop"
fi
if [ -d "${KALI_HOME}/.config" ] && [ "$(stat -c '%U' "${KALI_HOME}/.config")" != "${KALI_USER}" ]; then
    chown -R "${KALI_USER}:${KALI_USER}" "${KALI_HOME}/.config"
fi

# 4. Limpar PIDs/sockets antigos (evita falha ao reiniciar o container após crash/stop)
rm -f /run/dbus/pid \
      /var/run/xrdp/xrdp.pid \
      /var/run/xrdp/xrdp-sesman.pid \
      /tmp/.X*-lock \
      /tmp/.X11-unix/X* 2>/dev/null || true

mkdir -p /run/dbus /var/run/xrdp /var/log/xrdp
chmod 1777 /tmp /tmp/.X11-unix 2>/dev/null || true

# 5. Iniciar D-Bus (necessário para XFCE, menu Kali, área de transferência e notificações)
if command -v dbus-daemon >/dev/null 2>&1; then
    log "Iniciando D-Bus..."
    service dbus start >/dev/null 2>&1 || dbus-daemon --system --fork
fi

# 6. Iniciar PostgreSQL (útil para Metasploit Framework)
if [ "${ENABLE_POSTGRES}" = "true" ] && command -v service >/dev/null 2>&1; then
    if [ -d /etc/postgresql ]; then
        log "Iniciando PostgreSQL..."
        service postgresql start >/dev/null 2>&1 || log "Aviso: não foi possível iniciar PostgreSQL."
        if [ "${INIT_MSFDB}" = "true" ] && command -v msfdb >/dev/null 2>&1; then
            log "Verificando/inicializando banco do Metasploit (msfdb)..."
            msfdb init >/dev/null 2>&1 || log "Aviso: msfdb init falhou ou já estava inicializado."
        fi
    fi
fi

# 7. Shutdown gracioso quando receber docker compose stop (SIGTERM/SIGINT)
XRDP_PID=""
cleanup() {
    log "Encerrando serviços (xRDP, PostgreSQL, D-Bus)..."
    if [ -n "${XRDP_PID}" ]; then
        kill -TERM "${XRDP_PID}" 2>/dev/null || true
    fi
    pkill -TERM xrdp-sesman 2>/dev/null || true
    if [ "${ENABLE_POSTGRES}" = "true" ]; then
        service postgresql stop >/dev/null 2>&1 || true
    fi
    service dbus stop >/dev/null 2>&1 || true
    log "Container finalizado com segurança."
    exit 0
}
trap cleanup SIGTERM SIGINT

# 8. Iniciar xrdp-sesman em background e xrdp em foreground
log "Iniciando xrdp-sesman..."
/usr/sbin/xrdp-sesman

log "Iniciando servidor xRDP na porta 3389 (ABNT2 / PT-BR / TZ=${TZ})..."
/usr/sbin/xrdp --nodaemon &
XRDP_PID=$!

# Aguarda o processo principal do xRDP enquanto responde a sinais
wait "${XRDP_PID}"
