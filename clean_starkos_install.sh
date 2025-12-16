#!/usr/bin/env bash
# =============================================================================
# StarkOS Lab Installer - Clean Version
# Instalace Kali Linux kontejneru s systemd-nspawn
# =============================================================================

set -euo pipefail

# Načtení centrální konfigurace
if [[ -f /opt/starko-workspace/lib/config.sh ]]; then
    source /opt/starko-workspace/lib/config.sh
else
    echo "VAROVÁNÍ: Centrální konfigurace nenalezena, používám lokální nastavení"
fi

# --- Konfigurace ---
MACHINE="${STARKOS_MACHINE:-starkos_kali}"
BRIDGE="ve-$MACHINE"
INSTALL_DIR="${STARKOS_INSTALL_DIR:-/srv}"
ROOTFS_DIR="$INSTALL_DIR/$MACHINE"

# URL a kontrolní součty (AKTUALIZUJ před použitím!)
TARBALL_URL="https://http.kali.org/kali-images/kali-2024.4/kali-linux-2024.4-live-arm64.tar.xz"
TARBALL_SHA256="PLACEHOLDER_SHA256"  # Nahraď skutečným SHA256

TOOLKIT_PATH="${STARKOS_TOOLKIT_PATH:-/home/starko/starkos-deb/Toolkit.tar.xz}"
TOOLKIT_SHA256="PLACEHOLDER_SHA256"

ICON_URL="https://example.com/starkos-icon.png"
ICON_SHA256="PLACEHOLDER_SHA256"

# Cesty
NSPAWN_CONF="/etc/systemd/nspawn/${MACHINE}.nspawn"
START_SCRIPT="/usr/local/bin/start_${MACHINE}.sh"
STOP_SCRIPT="/usr/local/bin/stop_${MACHINE}.sh"
DESKTOP_ICON_DIR="/home/$SUDO_USER/Desktop"
ICON_PATH="/usr/share/icons/hicolor/128x128/apps/starkos.png"
DESKTOP_FILE="$DESKTOP_ICON_DIR/start_${MACHINE}.desktop"

LOG_FILE="${LOG_FILE:-/var/log/starkos_install.log}"
TEMP_DIR=""

# --- Funkce ---
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

cleanup() {
    local exit_code=$?
    if [[ -n "$TEMP_DIR" && -d "$TEMP_DIR" ]]; then
        log "Uklízím dočasné soubory: $TEMP_DIR"
        rm -rf "$TEMP_DIR"
    fi
    
    if [[ $exit_code -eq 0 ]]; then
        [[ "$USE_DIALOG" == "true" ]] && zenity --info \
            --title="Instalace StarkOS" \
            --text="✅ Instalace dokončena!\n\nLog: ${LOG_FILE}\n\nNa ploše byla vytvořena ikona 'Spustit StarkOS'."
    else
        [[ "$USE_DIALOG" == "true" ]] && zenity --error \
            --title="Chyba instalace" \
            --text="❌ Instalace selhala! Viz log: ${LOG_FILE}"
    fi
    exit "$exit_code"
}

show_help() {
    cat << EOF
Použití: sudo ./install_starkos_lab.sh [možnosti]

Instalační skript pro StarkOS Lab (Kali Linux kontejner)

Možnosti:
  --help, -h          Zobrazí tuto nápovědu
  --no-dialog         Spustí instalaci bez GUI dialogů
  --skip-tools        Přeskočí instalaci dodatečných nástrojů
  --skip-toolkit      Přeskočí instalaci MAKEJ Toolkit
  --debug             Zapne debug výstup

Proměnné prostředí:
  STARKOS_MACHINE     Název kontejneru (výchozí: starkos_kali)
  STARKOS_INSTALL_DIR Instalační adresář (výchozí: /srv)
  LOG_FILE            Cesta k log souboru

Příklad:
  sudo STARKOS_MACHINE=kali_test ./install_starkos_lab.sh --no-dialog
EOF
    exit 0
}

download_or_copy() {
    local source=$1
    local dest=$2
    local expected_sha256=$3
    local description=$4
    
    log "Zpracovávám ${description}..."
    
    # Stahování nebo kopírování
    if [[ "$source" =~ ^https?:// ]]; then
        if [[ -f "$dest" ]]; then
            log "Soubor již existuje, přeskakuji stahování"
        else
            log "Stahuji z $source"
            if [[ "$USE_DIALOG" == "true" ]]; then
                wget --progress=bar:force:noscroll -O "$dest" "$source" 2>&1 | \
                zenity --progress --title="Stahování ${description}" \
                    --text="Probíhá stahování..." --pulsate --no-cancel --auto-close
            else
                wget -O "$dest" "$source"
            fi
        fi
    elif [[ -f "$source" ]]; then
        log "Používám lokální soubor: $source"
        cp "$source" "$dest"
    else
        log "CHYBA: Neplatný zdroj: $source"
        return 1
    fi
    
    # Ověření integrity
    if [[ "$expected_sha256" != "PLACEHOLDER_SHA256" ]]; then
        log "Ověřuji integritu souboru..."
        local actual_sha256=$(sha256sum "$dest" | awk '{print $1}')
        
        if [[ "$actual_sha256" != "$expected_sha256" ]]; then
            log "CHYBA: Kontrolní součet nesouhlasí!"
            log "  Očekáváno: $expected_sha256"
            log "  Zjištěno:  $actual_sha256"
            return 1
        fi
        log "Integrita ověřena ✓"
    else
        log "VAROVÁNÍ: Kontrolní součet není nastaven, přeskakuji ověření"
    fi
    
    return 0
}

extract_tarball() {
    local tarball=$1
    local dest_dir=$2
    local description=$3
    
    if [[ -d "$dest_dir" && -n "$(ls -A "$dest_dir")" ]]; then
        log "Adresář $dest_dir není prázdný, přeskakuji rozbalení"
        return 0
    fi
    
    log "Rozbaluji ${description} do $dest_dir..."
    mkdir -p "$dest_dir"
    tar -xJf "$tarball" -C "$dest_dir"
}

pre_flight_checks() {
    log "Provádím úvodní kontroly..."
    
    # Root oprávnění
    if [[ $EUID -ne 0 ]]; then
        [[ "$USE_DIALOG" == "true" ]] && zenity --error \
            --title="Chyba oprávnění" \
            --text="Tento skript musí být spuštěn jako root (sudo)"
        exit 1
    fi
    
    if [[ -z "${SUDO_USER:-}" ]]; then
        [[ "$USE_DIALOG" == "true" ]] && zenity --error \
            --title="Chyba oprávnění" \
            --text="Spusť skript přes sudo"
        exit 1
    fi
    
    # Kontrola příkazů
    local needed_commands="wget tar systemd-nspawn sha256sum"
    for cmd in $needed_commands; do
        if ! command -v "$cmd" &>/dev/null; then
            log "Chybí příkaz '$cmd', instaluji..."
            apt-get update
            apt-get install -y "$cmd" || {
                log "CHYBA: Nepodařilo se nainstalovat '$cmd'"
                exit 1
            }
        fi
    done
    
    log "Úvodní kontroly dokončeny ✓"
}

setup_networking() {
    log "Zjišťuji síťové nastavení..."
    
    # Detekce DNS
    local primary_dns=$(grep -m1 '^nameserver' /etc/resolv.conf | awk '{print $2}' || echo "8.8.8.8")
    log "Detekovaný DNS server: $primary_dns"
    
    # Vytvoření nspawn konfigurace
    log "Vytvářím konfiguraci nspawn: $NSPAWN_CONF"
    mkdir -p "$(dirname "$NSPAWN_CONF")"
    
    cat > "$NSPAWN_CONF" <<EOF
[Exec]
Boot=yes

[Network]
VirtualEthernet=yes
Bridge=$BRIDGE
DNS=$primary_dns

[Files]
Bind=/tmp/.X11-unix:/tmp/.X11-unix
EOF
}

install_additional_tools() {
    if [[ "$INSTALL_TOOLS" != "true" ]]; then
        return 0
    fi
    
    log "Instaluji dodatečné nástroje do kontejneru..."
    
    systemd-nspawn -qD "$ROOTFS_DIR" /bin/bash <<'EOTOOLS'
apt-get update
apt-get install -y tmux zsh neovim git powerline fonts-powerline
echo "source /usr/share/powerline/bindings/zsh/powerline.sh" >> /etc/zsh/zshrc
chsh -s /usr/bin/zsh kali
EOTOOLS
    
    log "Dodatečné nástroje nainstalovány ✓"
}

install_toolkit() {
    if [[ "$INSTALL_TOOLKIT" != "true" ]]; then
        return 0
    fi
    
    if [[ "$USE_DIALOG" == "true" ]]; then
        if ! zenity --question \
            --title="Volitelná instalace" \
            --text="Chcete nainstalovat MAKEJ Toolkit Ultra?\nCesta: ${TOOLKIT_PATH}"; then
            log "Instalace toolkitu přeskočena na žádost uživatele"
            INSTALL_TOOLKIT="false"
            return 0
        fi
    fi
    
    if [[ ! -f "$TOOLKIT_PATH" ]]; then
        log "VAROVÁNÍ: Toolkit nebyl nalezen: $TOOLKIT_PATH"
        return 0
    fi
    
    log "Instaluji MAKEJ Toolkit Ultra..."
    local toolkit_name=$(basename "$TOOLKIT_PATH")
    download_or_copy "$TOOLKIT_PATH" "${TEMP_DIR}/${toolkit_name}" \
        "$TOOLKIT_SHA256" "MAKEJ Toolkit Ultra"
    extract_tarball "${TEMP_DIR}/${toolkit_name}" \
        "$ROOTFS_DIR/makej_toolkit" "MAKEJ Toolkit Ultra"
}

create_start_script() {
    log "Vytvářím startovací skript: $START_SCRIPT"
    
    cat > "$START_SCRIPT" <<EOF
#!/usr/bin/env bash
xhost +local:
exec systemd-nspawn -qD "$ROOTFS_DIR" \\
  --hostname=$MACHINE \\
  --network-bridge=$BRIDGE \\
  --setenv=DISPLAY="\$DISPLAY" \\
  --bind=/tmp/.X11-unix:/tmp/.X11-unix \\
  --boot
EOF
    chmod +x "$START_SCRIPT"
}

create_stop_script() {
    log "Vytvářím vypínací skript: $STOP_SCRIPT"
    
    cat > "$STOP_SCRIPT" <<EOF
#!/usr/bin/env bash
machinectl terminate $MACHINE || echo "Nepodařilo se ukončit $MACHINE"
EOF
    chmod +x "$STOP_SCRIPT"
}

create_desktop_icon() {
    log "Vytvářím ikonu na plochu..."
    
    # Stažení ikony (pokud je URL)
    if [[ "$ICON_URL" =~ ^https?:// ]]; then
        mkdir -p "$(dirname "$ICON_PATH")"
        download_or_copy "$ICON_URL" "$ICON_PATH" "$ICON_SHA256" "ikonu pro StarkOS"
        chmod 644 "$ICON_PATH"
    fi
    
    # Desktop soubor
    mkdir -p "$DESKTOP_ICON_DIR"
    cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Spustit StarkOS
Comment=Spustí izolované kontejnerové prostředí StarkOS
Exec=pkexec $START_SCRIPT
Terminal=false
Icon=starkos
Path=
Categories=System;
EOF
    
    chown "$SUDO_USER:$SUDO_USER" "$DESKTOP_FILE"
    chmod +x "$DESKTOP_FILE"
}

# --- Hlavní instalační proces ---
main() {
    # Zpracování argumentů
    USE_DIALOG=true
    INSTALL_TOOLS=true
    INSTALL_TOOLKIT=true
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help) show_help ;;
            --no-dialog) USE_DIALOG=false ;;
            --skip-tools) INSTALL_TOOLS=false ;;
            --skip-toolkit) INSTALL_TOOLKIT=false ;;
            --debug) set -x ;;
            *) log "Neznámý parametr: $1"; show_help ;;
        esac
        shift
    done
    
    # Trap pro cleanup
    trap cleanup EXIT ERR
    
    # Vytvoření temp adresáře
    TEMP_DIR=$(mktemp -d)
    
    log "========================================="
    log "StarkOS Lab Installer"
    log "========================================="
    
    pre_flight_checks
    
    # Uvítání
    [[ "$USE_DIALOG" == "true" ]] && zenity --info \
        --title="Instalace StarkOS" \
        --text="Vítejte v instalačním skriptu StarkOS!\n\nBude provedeno:\n• Instalace závislostí\n• Stažení Kali rootfs\n• Vytvoření spouštěcích skriptů\n• Vytvoření ikony na plochu"
    
    # Instalace závislostí
    log "Instaluji závislosti..."
    apt-get update
    apt-get install -y wget tar systemd-container coreutils zenity
    
    # Stažení a instalace Kali rootfs
    local tarball_name=$(basename "$TARBALL_URL")
    download_or_copy "$TARBALL_URL" "${TEMP_DIR}/${tarball_name}" \
        "$TARBALL_SHA256" "Kali rootfs"
    extract_tarball "${TEMP_DIR}/${tarball_name}" "$ROOTFS_DIR" "Kali rootfs"
    
    # Konfigurace
    setup_networking
    install_additional_tools
    install_toolkit
    
    # Vytvoření skriptů a ikonky
    create_start_script
    create_stop_script
    create_desktop_icon
    
    log "========================================="
    log "Instalace úspěšně dokončena!"
    log "========================================="
    log ""
    log "Spuštění: $START_SCRIPT"
    log "Zastavení: $STOP_SCRIPT"
    log "Desktop ikona: $DESKTOP_FILE"
}

main "$@"
