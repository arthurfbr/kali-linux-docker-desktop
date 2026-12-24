# syntax=docker/dockerfile:1
# ==============================================================================
# Kali Linux "VM-Style" Environment for Desec Security Labs
# Base: Official Kali Linux Rolling Release
# ==============================================================================
FROM kalilinux/kali-rolling:latest

ARG DEBIAN_FRONTEND=noninteractive
ARG TZ=America/Sao_Paulo
ARG KALI_USER=kali
ARG KALI_UID=1000
ARG KALI_GID=1000

ENV TZ=${TZ} \
    LANG=pt_BR.UTF-8 \
    LANGUAGE=pt_BR:pt:en \
    LC_ALL=pt_BR.UTF-8 \
    DEBIAN_FRONTEND=noninteractive

# Mantém cache de pacotes .deb no BuildKit (acelera rebuilds e evita perder downloads)
RUN rm -f /etc/apt/apt.conf.d/docker-clean \
    && echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' > /etc/apt/apt.conf.d/keep-cache \
    && echo 'Acquire::Retries "5";' > /etc/apt/apt.conf.d/99retries

# ------------------------------------------------------------------------------
# 1. Base system, timezone (America/Sao_Paulo) & locale (PT-BR)
# ------------------------------------------------------------------------------
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        wget \
        gnupg \
        sudo \
        tzdata \
        locales \
        keyboard-configuration \
        dbus \
        dbus-x11 \
        polkitd \
        pkexec \
        x11-xkb-utils \
        x11-xserver-utils \
    && ln -snf "/usr/share/zoneinfo/${TZ}" /etc/localtime \
    && echo "${TZ}" > /etc/timezone \
    && dpkg-reconfigure -f noninteractive tzdata \
    && sed -i 's/^# *\(pt_BR.UTF-8\)/\1/' /etc/locale.gen \
    && sed -i 's/^# *\(en_US.UTF-8\)/\1/' /etc/locale.gen \
    && locale-gen \
    && update-locale LANG=pt_BR.UTF-8 \
    && printf 'XKBMODEL="abnt2"\nXKBLAYOUT="br"\nXKBVARIANT=""\nXKBOPTIONS=""\nBACKSPACE="guess"\n' > /etc/default/keyboard

# ------------------------------------------------------------------------------
# 2A. Desktop Oficial do Kali (XFCE + temas + menu categorizado + xRDP + Firefox)
# ------------------------------------------------------------------------------
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    echo "ssl-cert ssl-cert/make-snakeoil boolean true" | debconf-set-selections \
    && apt-get update \
    && apt-get install -y \
        kali-desktop-xfce \
        kali-themes \
        kali-menu \
        xrdp \
        xorgxrdp \
        ssl-cert \
        xfce4-terminal \
        firefox-esr

# ------------------------------------------------------------------------------
# 2B. Arsenal de Pentest (kali-linux-default + ferramentas extras Desec)
# ------------------------------------------------------------------------------
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    echo "wireshark-common wireshark-common/install-setuid boolean true" | debconf-set-selections \
    && apt-get update \
    && apt-get install -y \
        kali-linux-default \
        burpsuite \
        wireshark \
        gobuster \
        ffuf \
        impacket-scripts \
        evil-winrm \
        proxychains4 \
        gcc \
        mingw-w64 \
        python3-pip \
        tmux \
        git \
        openvpn \
        postgresql \
        iproute2 \
        iputils-ping \
        net-tools \
        unzip \
        jq \
        vim \
        nano

# ------------------------------------------------------------------------------
# 2C. Wordlists & SecLists (com rockyou.txt já descompactado)
# ------------------------------------------------------------------------------
RUN --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    apt-get update \
    && apt-get install -y \
        seclists \
        wordlists \
    && if [ -f /usr/share/wordlists/rockyou.txt.gz ] && [ ! -f /usr/share/wordlists/rockyou.txt ]; then \
        gzip -d /usr/share/wordlists/rockyou.txt.gz; \
       fi

# ------------------------------------------------------------------------------
# 3. Create 'kali' user with passwordless sudo & Wireshark capture rights
# ------------------------------------------------------------------------------
RUN if ! getent group "${KALI_GID}" >/dev/null; then \
        groupadd -g "${KALI_GID}" "${KALI_USER}"; \
    fi \
    && if ! id -u "${KALI_USER}" >/dev/null 2>&1; then \
        useradd -m -u "${KALI_UID}" -g "${KALI_GID}" -s /bin/bash -G sudo,wireshark "${KALI_USER}"; \
    else \
        usermod -aG sudo,wireshark "${KALI_USER}"; \
    fi \
    && echo "${KALI_USER} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${KALI_USER}" \
    && chmod 0440 "/etc/sudoers.d/${KALI_USER}" \
    && usermod -aG ssl-cert xrdp \
    && mkdir -p "/home/${KALI_USER}/Desktop/desec" /run/dbus /var/run/xrdp \
    && chown -R "${KALI_USER}:${KALI_GID}" "/home/${KALI_USER}"

# ------------------------------------------------------------------------------
# 4. Configure xRDP for smooth VM-like experience (clipboard, colors, ABNT2)
# ------------------------------------------------------------------------------
RUN sed -i 's/^max_bpp=.*/max_bpp=32/' /etc/xrdp/xrdp.ini \
    && sed -i 's/^xserverbpp=.*/xserverbpp=32/' /etc/xrdp/xrdp.ini \
    && sed -i 's/^crypt_level=.*/crypt_level=high/' /etc/xrdp/xrdp.ini \
    && sed -i 's/^tcp_nodelay=.*/tcp_nodelay=true/' /etc/xrdp/xrdp.ini \
    && sed -i 's/^tcp_keepalive=.*/tcp_keepalive=true/' /etc/xrdp/xrdp.ini \
    && sed -i 's/^use_fastpath=.*/use_fastpath=both/' /etc/xrdp/xrdp.ini \
    && sed -i 's/^#FuseMountName=.*/FuseMountName=thinclient_drives/' /etc/xrdp/sesman.ini \
    && printf '#!/bin/sh\nunset DBUS_SESSION_BUS_ADDRESS\nunset XDG_RUNTIME_DIR\nexport LANG=pt_BR.UTF-8\nexport LC_ALL=pt_BR.UTF-8\nsetxkbmap -model abnt2 -layout br 2>/dev/null || true\nif [ -f "$HOME/.xsession" ]; then\n    exec /bin/sh "$HOME/.xsession"\nfi\nexec startxfce4\n' > /etc/xrdp/startwm.sh \
    && chmod +x /etc/xrdp/startwm.sh

# Disable annoying colord / PackageKit polkit authentication popups in xRDP
RUN mkdir -p /etc/polkit-1/rules.d \
    && cat <<'EOF' > /etc/polkit-1/rules.d/02-allow-colord.rules
polkit.addRule(function(action, subject) {
    if ((action.id == "org.freedesktop.color-manager.create-device" ||
         action.id == "org.freedesktop.color-manager.create-profile" ||
         action.id == "org.freedesktop.color-manager.delete-device" ||
         action.id == "org.freedesktop.color-manager.delete-profile" ||
         action.id == "org.freedesktop.color-manager.modify-device" ||
         action.id == "org.freedesktop.color-manager.modify-profile") &&
        subject.isInGroup("sudo")) {
        return polkit.Result.YES;
    }
});
EOF

# Default XFCE session & keyboard autostart template (copied to /home/kali by entrypoint if missing)
RUN mkdir -p /etc/skel/.config/autostart \
    && printf '#!/bin/sh\nexport LANG=pt_BR.UTF-8\nexport LC_ALL=pt_BR.UTF-8\nsetxkbmap -model abnt2 -layout br 2>/dev/null || true\nexec dbus-launch --exit-with-session startxfce4\n' > /etc/skel/.xsession \
    && chmod +x /etc/skel/.xsession \
    && cat <<'EOF' > /etc/skel/.config/autostart/abnt2-keyboard.desktop
[Desktop Entry]
Type=Application
Name=Keyboard ABNT2 (PT-BR)
Exec=setxkbmap -model abnt2 -layout br
OnlyShowIn=XFCE;
RunHook=0
StartupNotify=false
Terminal=false
Hidden=false
EOF

# ------------------------------------------------------------------------------
# 5. Entrypoint (handles services without systemd, password, permissions)
# ------------------------------------------------------------------------------
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN sed -i 's/\r$//' /usr/local/bin/entrypoint.sh \
    && chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 3389 4444 8000 8080 9001

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
