#!/usr/bin/env bash
# =============================================================================
# Starko Workspace - Configuration Library
# Centrální knihovna pro všechny skripty
# =============================================================================

# Zabránění duplicitnímu načtení
[[ -n "${STARKO_CONFIG_LOADED:-}" ]] && return 0
export STARKO_CONFIG_LOADED=1

# --- Výchozí hodnoty ---
: "${STARKO_INSTALL_DIR:=/opt/starko-workspace}"
: "${STARKO_CONFIG_DIR:=/etc/starko-workspace}"
: "${STARKO_LOG_DIR:=/var/log/starko-workspace}"
: "${STARKO_DATA_DIR:=$HOME/.starko-workspace}"

# Načtení konfigurace
if [[ -f "$STARKO_CONFIG_DIR/config.env" ]]; then
    source "$STARKO_CONFIG_DIR/config.env"
fi

# --- Barvy ---
export STARKO_COLOR_RED='\033[0;31m'
export STARKO_COLOR_GREEN='\033[0;32m'
export STARKO_COLOR_YELLOW='\033[1;33m'
export STARKO_COLOR_BLUE='\033[0;34m'
export STARKO_COLOR_MAGENTA='\033[0;35m'
export STARKO_COLOR_CYAN='\033[0;36m'
export STARKO_COLOR_NC='\033[0m'

# --- Logging funkce ---
starko_log() {
    local level=$1
    shift
    local msg="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local log_file="${STARKO_LOG_FILE:-$STARKO_LOG_DIR/starko.log}"
    
    mkdir -p "$(dirname "$log_file")"
    echo "[${timestamp}] [${level}] ${msg}" >> "$log_file"
    
    case "$level" in
        ERROR)   echo -e "${STARKO_COLOR_RED}[ERROR]${STARKO_COLOR_NC} ${msg}" >&2 ;;
        WARN)    echo -e "${STARKO_COLOR_YELLOW}[WARN]${STARKO_COLOR_NC} ${msg}" ;;
        INFO)    echo -e "${STARKO_COLOR_GREEN}[INFO]${STARKO_COLOR_NC} ${msg}" ;;
        DEBUG)   [[ "${STARKO_DEBUG:-0}" == "1" ]] && echo -e "${STARKO_COLOR_BLUE}[DEBUG]${STARKO_COLOR_NC} ${msg}" ;;
    esac
}

starko_info() { starko_log "INFO" "$@"; }
starko_warn() { starko_log "WARN" "$@"; }
starko_error() { starko_log "ERROR" "$@"; }
starko_debug() { starko_log "DEBUG" "$@"; }

# --- Error handling ---
starko_die() {
    starko_error "$@"
    exit 1
}

starko_assert() {
    if ! "$@"; then
        starko_die "Assertion failed: $*"
    fi
}

# --- Detekce systému ---
starko_detect_os() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        echo "$ID"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        echo "macos"
    else
        echo "unknown"
    fi
}

starko_detect_arch() {
    uname -m
}

starko_is_raspberry_pi() {
    [[ -f /proc/device-tree/model ]] && grep -qi "raspberry" /proc/device-tree/model
}

# --- Path helpers ---
starko_get_module_path() {
    local module=$1
    echo "$STARKO_INSTALL_DIR/modules/$module"
}

starko_get_config_path() {
    local config=$1
    echo "$STARKO_CONFIG_DIR/$config"
}

starko_get_data_path() {
    local subdir=$1
    echo "$STARKO_DATA_DIR/$subdir"
}

# --- Konfigurace ---
starko_config_get() {
    local key=$1
    local default=${2:-}
    local value
    
    if [[ -f "$STARKO_CONFIG_DIR/config.env" ]]; then
        value=$(grep "^${key}=" "$STARKO_CONFIG_DIR/config.env" | cut -d= -f2- | tr -d '"')
    fi
    
    echo "${value:-$default}"
}

starko_config_set() {
    local key=$1
    local value=$2
    local config_file="$STARKO_CONFIG_DIR/config.env"
    
    if grep -q "^${key}=" "$config_file" 2>/dev/null; then
        sed -i "s|^${key}=.*|${key}=\"${value}\"|" "$config_file"
    else
        echo "${key}=\"${value}\"" >> "$config_file"
    fi
}

# --- Utility funkce ---
starko_command_exists() {
    command -v "$1" &>/dev/null
}

starko_ensure_root() {
    if [[ $EUID -ne 0 ]]; then
        starko_die "Tento skript vyžaduje root oprávnění. Použij sudo."
    fi
}

starko_ensure_user() {
    if [[ $EUID -eq 0 ]]; then
        starko_die "Tento skript nesmí být spuštěn jako root."
    fi
}

starko_get_sudo_user() {
    echo "${SUDO_USER:-$(whoami)}"
}

starko_run_as_user() {
    local user=$(starko_get_sudo_user)
    sudo -u "$user" "$@"
}

# --- Service management ---
starko_service_start() {
    local service=$1
    systemctl start "starko-${service}.service"
}

starko_service_stop() {
    local service=$1
    systemctl stop "starko-${service}.service"
}

starko_service_restart() {
    local service=$1
    systemctl restart "starko-${service}.service"
}

starko_service_status() {
    local service=$1
    systemctl status "starko-${service}.service"
}

starko_service_enable() {
    local service=$1
    systemctl enable "starko-${service}.service"
}

# --- Network helpers ---
starko_get_local_ip() {
    ip -4 addr show | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | grep -v 127.0.0.1 | head -n1
}

starko_get_gateway() {
    ip route | grep default | awk '{print $3}' | head -n1
}

starko_get_dns() {
    grep nameserver /etc/resolv.conf | awk '{print $2}' | head -n1
}

starko_test_network() {
    ping -c 1 -W 2 8.8.8.8 &>/dev/null
}

# --- Docker helpers ---
starko_docker_installed() {
    starko_command_exists docker
}

starko_docker_running() {
    docker ps &>/dev/null
}

# --- Python helpers ---
starko_python_version() {
    python3 --version 2>&1 | awk '{print $2}'
}

starko_create_venv() {
    local venv_path=$1
    python3 -m venv "$venv_path"
}

starko_activate_venv() {
    local venv_path=$1
    source "$venv_path/bin/activate"
}

# --- File helpers ---
starko_backup_file() {
    local file=$1
    local backup="${file}.backup.$(date +%Y%m%d_%H%M%S)"
    
    if [[ -f "$file" ]]; then
        cp "$file" "$backup"
        starko_info "Backed up: $file -> $backup"
    fi
}

starko_safe_write() {
    local file=$1
    local content=$2
    local tmp="${file}.tmp"
    
    echo "$content" > "$tmp"
    mv "$tmp" "$file"
}

# --- Progress helpers ---
starko_spinner() {
    local pid=$1
    local delay=0.1
    local spinstr='|/-\'
    
    while ps -p $pid &>/dev/null; do
        local temp=${spinstr#?}
        printf " [%c]  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b\b"
    done
    printf "    \b\b\b\b"
}

starko_progress_bar() {
    local current=$1
    local total=$2
    local width=50
    local percent=$((current * 100 / total))
    local completed=$((width * current / total))
    
    printf "\r["
    printf "%${completed}s" | tr ' ' '='
    printf "%$((width - completed))s" | tr ' ' ' '
    printf "] %3d%%" $percent
    
    if [[ $current -eq $total ]]; then
        echo ""
    fi
}

# --- Dialog helpers ---
starko_dialog_available() {
    starko_command_exists whiptail || starko_command_exists dialog
}

starko_menu() {
    local title=$1
    shift
    local options=("$@")
    
    if starko_command_exists whiptail; then
        whiptail --title "$title" --menu "Vyber možnost:" 20 70 10 "${options[@]}" 3>&1 1>&2 2>&3
    else
        echo "$title" >&2
        select opt in "${options[@]}"; do
            echo "$opt"
            break
        done
    fi
}

starko_yesno() {
    local question=$1
    
    if starko_command_exists whiptail; then
        whiptail --title "Potvrzení" --yesno "$question" 10 60
    else
        read -p "$question (y/n): " -n 1 -r
        echo
        [[ $REPLY =~ ^[Yy]$ ]]
    fi
}

starko_msgbox() {
    local message=$1
    
    if starko_command_exists whiptail; then
        whiptail --title "Informace" --msgbox "$message" 15 60
    else
        echo "$message"
        read -p "Stiskni Enter..."
    fi
}

# --- Module helpers ---
starko_module_installed() {
    local module=$1
    [[ -f "$STARKO_INSTALL_DIR/modules/$module/.installed" ]]
}

starko_module_mark_installed() {
    local module=$1
    touch "$STARKO_INSTALL_DIR/modules/$module/.installed"
}

starko_list_modules() {
    find "$STARKO_INSTALL_DIR/modules" -mindepth 1 -maxdepth 1 -type d -exec basename {} \;
}

# --- Cleanup ---
starko_cleanup_temp() {
    rm -rf /tmp/starko-*
}

# --- Init check ---
starko_check_initialized() {
    if [[ ! -f "$STARKO_CONFIG_DIR/config.env" ]]; then
        starko_die "Starko Workspace není inicializováno. Spusť instalátor."
    fi
}

# Export funkcí pro použití v subscriptech
export -f starko_log starko_info starko_warn starko_error starko_debug starko_die
export -f starko_detect_os starko_detect_arch starko_is_raspberry_pi
export -f starko_config_get starko_config_set
export -f starko_command_exists starko_ensure_root starko_ensure_user
export -f starko_service_start starko_service_stop starko_service_restart
export -f starko_get_local_ip starko_test_network
export -f starko_yesno starko_msgbox starko_menu

starko_debug "Configuration library loaded successfully"
