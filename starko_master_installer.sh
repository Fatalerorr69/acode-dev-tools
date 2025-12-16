#!/usr/bin/env bash
# =============================================================================
# Starko Workspace - Master Installer v2.0
# Universal installer pro všechny moduly
# =============================================================================

set -euo pipefail
IFS=$'\n\t'

# --- Konfigurace ---
INSTALL_DIR="${STARKO_INSTALL_DIR:-/opt/starko-workspace}"
CONFIG_DIR="${STARKO_CONFIG_DIR:-/etc/starko-workspace}"
LOG_DIR="${STARKO_LOG_DIR:-/var/log/starko-workspace}"
DATA_DIR="${STARKO_DATA_DIR:-$HOME/.starko-workspace}"
USER_HOME="${SUDO_USER_HOME:-$HOME}"

# Barvy pro výstup
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# --- Logging ---
LOG_FILE="$LOG_DIR/install_$(date +%Y%m%d_%H%M%S).log"

log() {
    local level=$1
    shift
    local msg="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${timestamp} [${level}] ${msg}" | tee -a "$LOG_FILE"
}

log_info() { log "INFO" "${GREEN}$*${NC}"; }
log_warn() { log "WARN" "${YELLOW}$*${NC}"; }
log_error() { log "ERROR" "${RED}$*${NC}"; }
log_debug() { [[ "${DEBUG:-0}" == "1" ]] && log "DEBUG" "${BLUE}$*${NC}"; }

# --- Error handling ---
error_exit() {
    log_error "$1"
    exit 1
}

cleanup() {
    local exit_code=$?
    if [[ $exit_code -ne 0 ]]; then
        log_error "Instalace selhala s kódem: $exit_code"
    fi
    log_info "Cleanup completed"
}

trap cleanup EXIT

# --- Detekce systému ---
detect_system() {
    log_info "Detekce systému..."
    
    OS_TYPE="unknown"
    ARCH=$(uname -m)
    
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS_TYPE="$ID"
        OS_VERSION="$VERSION_ID"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS_TYPE="macos"
    elif grep -qi microsoft /proc/version 2>/dev/null; then
        OS_TYPE="wsl"
    fi
    
    log_info "Detekován systém: $OS_TYPE $OS_VERSION ($ARCH)"
    
    # Kontrola Raspberry Pi
    if [[ -f /proc/device-tree/model ]]; then
        if grep -qi "raspberry" /proc/device-tree/model; then
            IS_RPI=true
            RPI_MODEL=$(cat /proc/device-tree/model)
            log_info "Raspberry Pi detekováno: $RPI_MODEL"
        fi
    fi
}

# --- Kontrola oprávnění ---
check_permissions() {
    if [[ $EUID -ne 0 ]]; then
        error_exit "Tento skript musí být spuštěn jako root (použij sudo)"
    fi
    
    if [[ -z "${SUDO_USER:-}" ]]; then
        error_exit "Nenalezen SUDO_USER. Spusť: sudo -E ./install.sh"
    fi
}

# --- Instalace závislostí ---
install_dependencies() {
    log_info "Instalace základních závislostí..."
    
    case "$OS_TYPE" in
        ubuntu|debian|raspbian)
            apt-get update
            apt-get install -y \
                curl wget git jq bc \
                python3 python3-pip python3-venv \
                dialog whiptail zenity \
                systemd coreutils \
                net-tools iproute2 \
                build-essential
            ;;
        fedora|centos|rhel)
            dnf install -y \
                curl wget git jq bc \
                python3 python3-pip \
                dialog newt \
                systemd coreutils \
                net-tools iproute \
                gcc make
            ;;
        arch|manjaro)
            pacman -Sy --noconfirm \
                curl wget git jq bc \
                python python-pip \
                dialog \
                systemd coreutils \
                net-tools iproute2 \
                base-devel
            ;;
        *)
            log_warn "Neznámý OS, přeskakuji instalaci závislostí"
            ;;
    esac
}

# --- Vytvoření adresářové struktury ---
create_directory_structure() {
    log_info "Vytváření adresářové struktury..."
    
    mkdir -p "$INSTALL_DIR"/{bin,lib,share,modules}
    mkdir -p "$CONFIG_DIR"
    mkdir -p "$LOG_DIR"
    mkdir -p "$DATA_DIR"/{projects,ai,android,docker}
    
    # Uživatelské adresáře
    local user_dirs="$USER_HOME/.starko-workspace"
    sudo -u "$SUDO_USER" mkdir -p "$user_dirs"/{config,cache,data}
    
    log_info "Adresářová struktura vytvořena"
}

# --- Generování konfiguračního souboru ---
generate_config() {
    log_info "Generování konfiguračního souboru..."
    
    cat > "$CONFIG_DIR/config.env" <<EOF
# Starko Workspace Configuration
# Generated: $(date)

# Paths
STARKO_INSTALL_DIR="$INSTALL_DIR"
STARKO_CONFIG_DIR="$CONFIG_DIR"
STARKO_LOG_DIR="$LOG_DIR"
STARKO_DATA_DIR="$DATA_DIR"

# System
STARKO_OS_TYPE="$OS_TYPE"
STARKO_ARCH="$ARCH"
STARKO_IS_RPI="${IS_RPI:-false}"

# User
STARKO_USER="$SUDO_USER"
STARKO_USER_HOME="$USER_HOME"

# Features
STARKO_ENABLE_AI=true
STARKO_ENABLE_ANDROID=true
STARKO_ENABLE_DOCKER=true
STARKO_ENABLE_VNC=true

# Network
STARKO_WEB_PORT=8080
STARKO_API_PORT=8081
STARKO_VNC_PORT=5900
EOF

    chmod 600 "$CONFIG_DIR/config.env"
    log_info "Konfigurační soubor vytvořen: $CONFIG_DIR/config.env"
}

# --- Instalace modulů ---
install_module() {
    local module=$1
    log_info "Instalace modulu: $module"
    
    local module_script="$INSTALL_DIR/modules/${module}/install.sh"
    if [[ -f "$module_script" ]]; then
        bash "$module_script"
    else
        log_warn "Instalační skript pro modul $module nenalezen"
    fi
}

# --- Menu pro výběr modulů ---
module_selection_menu() {
    local modules=(
        "ai" "AI Workspace (Ollama, GPT4All)" ON
        "android" "Android Toolkit (ADB, Fastboot)" ON
        "docker" "Docker Environment" ON
        "starkos" "StarkOS Gaming" OFF
        "ultraos" "UltraOS Android Tools" OFF
        "vnc" "VNC Remote Access" ON
    )
    
    if command -v whiptail &>/dev/null; then
        SELECTED_MODULES=$(whiptail --title "Starko Workspace Installer" \
            --checklist "Vyber moduly k instalaci:" 20 78 10 \
            "${modules[@]}" 3>&1 1>&2 2>&3)
    else
        log_warn "whiptail není dostupný, instaluji všechny moduly"
        SELECTED_MODULES="ai android docker vnc"
    fi
}

# --- Vytvoření helper skriptů ---
create_helper_scripts() {
    log_info "Vytváření helper skriptů..."
    
    # Hlavní spouštěč
    cat > "$INSTALL_DIR/bin/starko" <<'EOF'
#!/usr/bin/env bash
source /etc/starko-workspace/config.env
case "$1" in
    start) systemctl start starko-workspace ;;
    stop) systemctl stop starko-workspace ;;
    status) systemctl status starko-workspace ;;
    config) ${EDITOR:-nano} "$STARKO_CONFIG_DIR/config.env" ;;
    logs) tail -f "$STARKO_LOG_DIR"/*.log ;;
    *) echo "Usage: starko {start|stop|status|config|logs}" ;;
esac
EOF
    chmod +x "$INSTALL_DIR/bin/starko"
    ln -sf "$INSTALL_DIR/bin/starko" /usr/local/bin/starko
    
    log_info "Helper skripty vytvořeny"
}

# --- Systemd služba ---
create_systemd_service() {
    log_info "Vytváření systemd služby..."
    
    cat > /etc/systemd/system/starko-workspace.service <<EOF
[Unit]
Description=Starko Workspace
After=network.target

[Service]
Type=forking
User=$SUDO_USER
EnvironmentFile=$CONFIG_DIR/config.env
ExecStart=$INSTALL_DIR/bin/starko-daemon start
ExecStop=$INSTALL_DIR/bin/starko-daemon stop
Restart=on-failure
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable starko-workspace.service
    
    log_info "Systemd služba vytvořena"
}

# --- Závěrečné nastavení ---
finalize_installation() {
    log_info "Finalizace instalace..."
    
    # Nastavení oprávnění
    chown -R "$SUDO_USER:$SUDO_USER" "$DATA_DIR"
    chown -R "$SUDO_USER:$SUDO_USER" "$USER_HOME/.starko-workspace"
    
    # Vytvoření symlinků
    sudo -u "$SUDO_USER" bash <<EOF
ln -sf "$CONFIG_DIR/config.env" "$USER_HOME/.starko-workspace/config"
ln -sf "$LOG_DIR" "$USER_HOME/.starko-workspace/logs"
EOF
    
    log_info "Instalace dokončena!"
    log_info "Použij: starko start"
}

# --- Hlavní instalační funkce ---
main() {
    log_info "=== Starko Workspace Installer v2.0 ==="
    
    check_permissions
    detect_system
    
    mkdir -p "$LOG_DIR"
    
    log_info "Instalační adresář: $INSTALL_DIR"
    log_info "Konfigurační adresář: $CONFIG_DIR"
    log_info "Log adresář: $LOG_DIR"
    log_info "Data adresář: $DATA_DIR"
    
    install_dependencies
    create_directory_structure
    generate_config
    
    module_selection_menu
    
    for module in $SELECTED_MODULES; do
        module=$(echo "$module" | tr -d '"')
        install_module "$module"
    done
    
    create_helper_scripts
    create_systemd_service
    finalize_installation
    
    log_info "==================================="
    log_info "Instalace úspěšně dokončena!"
    log_info "==================================="
    log_info ""
    log_info "Další kroky:"
    log_info "  1. Zkontroluj konfiguraci: starko config"
    log_info "  2. Spusť službu: starko start"
    log_info "  3. Zkontroluj stav: starko status"
    log_info "  4. Zobraz logy: starko logs"
}

main "$@"
