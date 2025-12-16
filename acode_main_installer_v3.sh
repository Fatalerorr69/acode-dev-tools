#!/usr/bin/env bash
################################################################################
# ACODE DEV TOOLKIT v3.0 - Integrovaný Instalační Systém
# Kompletní vývojové prostředí s AI, analýzou kódu, Web GUI a interaktivním menu
# Autor: Starko | Optimalizace: 2025
################################################################################

set -euo pipefail
IFS=$'\n\t'

# ============================================================================
# BARVY A FORMÁTOVÁNÍ
# ============================================================================
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly BOLD='\033[1m'
readonly NC='\033[0m'

# ============================================================================
# KONFIGURACE A CESTY
# ============================================================================
readonly BASE="${HOME}/acode-dev-tools"
readonly BIN="${HOME}/.local/bin"
readonly CACHE="${HOME}/.cache/acode-dev"
readonly LOG_FILE="${CACHE}/install.log"
readonly CONFIG_DIR="${BASE}/config"
readonly PLUGINS_DIR="${BASE}/plugins"
readonly TEMPLATES_DIR="${BASE}/templates"
readonly REPORTS_DIR="${BASE}/reports"
readonly VERSION="3.0.0"
readonly REPO_URL="https://github.com/Fatalerorr69/acode-dev-tools"

# Zkontroluj, zda existuje log soubor
mkdir -p "${CACHE}"
touch "${LOG_FILE}"

# ============================================================================
# LOGGING FUNKCE
# ============================================================================
log_info() {
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${BLUE}[INFO]${NC} ${timestamp} - $1" | tee -a "${LOG_FILE}"
}

log_success() {
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${GREEN}[✓]${NC} ${timestamp} - $1" | tee -a "${LOG_FILE}"
}

log_warning() {
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${YELLOW}[⚠]${NC} ${timestamp} - $1" | tee -a "${LOG_FILE}"
}

log_error() {
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${RED}[✗]${NC} ${timestamp} - $1" | tee -a "${LOG_FILE}"
    exit 1
}

# ============================================================================
# FUNKCE PRO DETEKCI A INSTALACI
# ============================================================================
detect_package_manager() {
    if command -v pkg >/dev/null 2>&1; then
        echo "pkg"
    elif command -v apt >/dev/null 2>&1; then
        echo "apt"
    elif command -v pacman >/dev/null 2>&1; then
        echo "pacman"
    else
        echo "none"
    fi
}

install_package() {
    local pkg_name="$1"
    local pkg_manager
    
    if command -v "$pkg_name" >/dev/null 2>&1; then
        log_success "Balíček '$pkg_name' je již nainstalován"
        return 0
    fi
    
    pkg_manager=$(detect_package_manager)
    
    case "$pkg_manager" in
        pkg)
            log_info "Instaluji '$pkg_name' pomocí pkg..."
            pkg install -y "$pkg_name" || return 1
            ;;
        apt)
            log_info "Instaluji '$pkg_name' pomocí apt..."
            apt-get update && apt-get install -y "$pkg_name" || return 1
            ;;
        pacman)
            log_info "Instaluji '$pkg_name' pomocí pacman..."
            pacman -Sy --noconfirm "$pkg_name" || return 1
            ;;
        *)
            log_warning "Nelze nainstalovat '$pkg_name' - žádný balíčkovač není dostupný"
            return 1
            ;;
    esac
    
    log_success "Balíček '$pkg_name' nainstalován"
    return 0
}

# ============================================================================
# INICIALIZACE STRUKTURY
# ============================================================================
initialize_structure() {
    log_info "Vytvářím adresářovou strukturu..."
    
    local dirs=(
        "${BASE}"
        "${BASE}/core"
        "${BASE}/ai"
        "${BASE}/gui"
        "${BASE}/web"
        "${BASE}/watcher"
        "${BASE}/utils"
        "${BASE}/plugins"
        "${BASE}/templates/{js,python,html}"
        "${BASE}/reports"
        "${CONFIG_DIR}"
        "${BIN}"
        "${CACHE}"
    )
    
    for dir in "${dirs[@]}"; do
        mkdir -p "$dir"
    done
    
    log_success "Adresářová struktura vytvořena"
}

# ============================================================================
# INSTALACE ZÁKLADNÍCH NÁSTROJŮ
# ============================================================================
install_dependencies() {
    log_info "Instalace základních závislostí..."
    
    local packages=(
        "git"
        "curl"
        "wget"
        "dialog"
        "unzip"
        "nodejs"
        "npm"
        "zsh"
        "inotify-tools"
    )
    
    for pkg in "${packages[@]}"; do
        install_package "$pkg" || log_warning "Balíček '$pkg' se nepodařilo nainstalovat"
    done
    
    log_success "Základní závislosti nainstalovány"
}

# ============================================================================
# KONFIGURACE ZSH A OH-MY-ZSH
# ============================================================================
setup_zsh() {
    log_info "Konfigurace zsh a oh-my-zsh..."
    
    # Nastav zsh jako výchozí shell
    chsh -s "$(command -v zsh)" || log_warning "Nelze nastavit zsh jako výchozí shell"
    
    # Instaluj oh-my-zsh
    if [ ! -d "${HOME}/.oh-my-zsh" ]; then
        log_info "Instaluji oh-my-zsh..."
        sh -c "$(curl -fsSL https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" || log_warning "oh-my-zsh instalace selhala"
    fi
    
    # Instaluj pluginy
    local zsh_custom="${ZSH_CUSTOM:-${HOME}/.oh-my-zsh/custom}"
    
    if [ ! -d "${zsh_custom}/plugins/zsh-syntax-highlighting" ]; then
        git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "${zsh_custom}/plugins/zsh-syntax-highlighting" 2>/dev/null || true
    fi
    
    if [ ! -d "${zsh_custom}/plugins/zsh-autosuggestions" ]; then
        git clone https://github.com/zsh-users/zsh-autosuggestions.git "${zsh_custom}/plugins/zsh-autosuggestions" 2>/dev/null || true
    fi
    
    # Aktualizuj .zshrc
    if [ -f "${HOME}/.zshrc" ]; then
        if ! grep -q "zsh-syntax-highlighting\|zsh-autosuggestions" "${HOME}/.zshrc"; then
            sed -i 's/plugins=(git)/plugins=(git zsh-autosuggestions zsh-syntax-highlighting)/' "${HOME}/.zshrc"
        fi
    fi
    
    log_success "Zsh a oh-my-zsh nakonfigurováno"
}

# ============================================================================
# VYTVOŘENÍ CORE MODULŮ
# ============================================================================
create_core_modules() {
    log_info "Vytváření core modulů..."
    
    # env.sh
    cat > "${BASE}/core/env.sh" << 'CORE_EOF'
#!/usr/bin/env bash
export ACODE_DEV_HOME="${HOME}/acode-dev-tools"
export ACODE_CACHE="${HOME}/.cache/acode-dev"
export ACODE_CONFIG="${ACODE_DEV_HOME}/config"
export ACODE_PLUGINS="${ACODE_DEV_HOME}/plugins"
export ACODE_REPORTS="${ACODE_DEV_HOME}/reports"
export PATH="${HOME}/.local/bin:${PATH}"
CORE_EOF
    chmod +x "${BASE}/core/env.sh"
    
    # logger.sh
    cat > "${BASE}/core/logger.sh" << 'LOGGER_EOF'
#!/usr/bin/env bash
log_info() { echo -e "[INFO] $1"; }
log_success() { echo -e "[✓] $1"; }
log_warning() { echo -e "[⚠] $1"; }
log_error() { echo -e "[✗] $1" >&2; }
LOGGER_EOF
    chmod +x "${BASE}/core/logger.sh"
    
    log_success "Core moduly vytvořeny"
}

# ============================================================================
# VYTVOŘENÍ AI MODULŮ
# ============================================================================
create_ai_modules() {
    log_info "Vytváření AI modulů..."
    
    # ai_config.env
    cat > "${CONFIG_DIR}/ai_config.env" << 'AI_CONFIG_EOF'
AI_MODEL_LIGHT="phi"
AI_MODEL_FULL="codellama:7b"
AI_ENABLED=true
AI_TIMEOUT=30
AI_CONFIG_EOF
    
    # install_ai.sh
    cat > "${BASE}/ai/install_ai.sh" << 'AI_INSTALL_EOF'
#!/usr/bin/env bash
set -e
if ! command -v ollama >/dev/null 2>&1; then
    echo "[*] Instaluji Ollama..."
    curl -fsSL https://ollama.ai/install.sh | sh || echo "Manuální instalace Ollama"
fi
echo "[*] Stahuji AI modely..."
ollama pull phi &
ollama pull codellama:7b &
wait
echo "[✓] AI modely staženy"
AI_INSTALL_EOF
    chmod +x "${BASE}/ai/install_ai.sh"
    
    # ai_analyze.sh
    cat > "${BASE}/ai/ai_analyze.sh" << 'AI_ANALYZE_EOF'
#!/usr/bin/env bash
source "${ACODE_DEV_HOME}/core/env.sh"
source "${ACODE_CONFIG}/ai_config.env"

PROJECT="${1:-.}"
if [ ! -d "$PROJECT" ]; then
    echo "[✗] Projekt neexistuje: $PROJECT"
    exit 1
fi

echo "[*] Spouštím AI analýzu projektu..."
if command -v ollama >/dev/null 2>&1; then
    timeout ${AI_TIMEOUT}s ollama run ${AI_MODEL_LIGHT} \
        "Analyze this project structure for code quality issues and suggest improvements: $(find "$PROJECT" -type f -name "*.js" -o -name "*.py" | head -5)" \
        || echo "[⚠] AI analýza vypršela časovým limitem"
else
    echo "[⚠] Ollama není nainstalováno - nainstaluj pomocí: bash ${BASE}/ai/install_ai.sh"
fi
AI_ANALYZE_EOF
    chmod +x "${BASE}/ai/ai_analyze.sh"
    
    # ai_autofix.sh
    cat > "${BASE}/ai/ai_autofix.sh" << 'AI_AUTOFIX_EOF'
#!/usr/bin/env bash
source "${ACODE_DEV_HOME}/core/env.sh"
source "${ACODE_CONFIG}/ai_config.env"

echo "[*] Spouštím AI autofix..."
BACKUP_DIR=".ai_backup_$(date +%s)"
cp -r . "$BACKUP_DIR"
echo "[*] Záloha vytvořena: $BACKUP_DIR"

if command -v ollama >/dev/null 2>&1; then
    ollama run ${AI_MODEL_FULL} \
        "Generate a unified diff patch to fix bugs and improve code quality" > fix.patch || true
    if [ -s fix.patch ]; then
        patch -p1 < fix.patch && echo "[✓] Opravy aplikovány"
    else
        echo "[⚠] Žádné opravy nebyly vygenerovány"
    fi
else
    echo "[✗] Ollama není dostupné"
    rm -rf "$BACKUP_DIR"
    exit 1
fi
AI_AUTOFIX_EOF
    chmod +x "${BASE}/ai/ai_autofix.sh"
    
    log_success "AI moduly vytvořeny"
}

# ============================================================================
# VYTVOŘENÍ WATCH MODULŮ
# ============================================================================
create_watch_modules() {
    log_info "Vytváření watch modulů..."
    
    cat > "${BASE}/watcher/watch_ai.sh" << 'WATCH_EOF'
#!/usr/bin/env bash
source "${ACODE_DEV_HOME}/core/env.sh"

PROJECT="${1:-.}"
echo "[*] Watch mode aktivován pro: $PROJECT"

if ! command -v inotifywait >/dev/null 2>&1; then
    echo "[✗] inotify-tools nejsou nainstalovány"
    exit 1
fi

inotifywait -m -r -e modify,create,delete "$PROJECT" |
while read -r directory events filename; do
    echo "[*] $(date '+%H:%M:%S') Detekována změna: $filename"
    bash "${ACODE_DEV_HOME}/ai/ai_analyze.sh" "$PROJECT"
done
WATCH_EOF
    chmod +x "${BASE}/watcher/watch_ai.sh"
    
    log_success "Watch moduly vytvořeny"
}

# ============================================================================
# VYTVOŘENÍ WEB GUI
# ============================================================================
create_web_gui() {
    log_info "Vytváření Web GUI..."
    
    cat > "${BASE}/web/server.sh" << 'WEB_EOF'
#!/usr/bin/env bash
PORT="${1:-8686}"
WORKDIR="${ACODE_DEV_HOME}"

echo "[*] Spouštím Web GUI na portu $PORT..."
echo "[*] Přístup: http://localhost:$PORT"

html_content() {
    cat << 'HTML'
<!DOCTYPE html>
<html lang="cs">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Acode Dev Toolkit v3.0</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            background: linear-gradient(135deg, #0f172a 0%, #1a1f3a 100%);
            color: #e2e8f0;
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            padding: 20px;
        }
        .container {
            max-width: 1200px;
            margin: 0 auto;
        }
        header {
            text-align: center;
            margin-bottom: 40px;
            border-bottom: 2px solid #60a5fa;
            padding-bottom: 20px;
        }
        h1 {
            color: #60a5fa;
            font-size: 2.5em;
            margin-bottom: 10px;
        }
        .version {
            color: #94a3b8;
            font-size: 0.9em;
        }
        .grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            margin-bottom: 40px;
        }
        .card {
            background: rgba(30, 41, 59, 0.8);
            border: 1px solid #334155;
            border-radius: 8px;
            padding: 20px;
            transition: all 0.3s ease;
            cursor: pointer;
        }
        .card:hover {
            border-color: #60a5fa;
            box-shadow: 0 0 20px rgba(96, 165, 250, 0.2);
            transform: translateY(-5px);
        }
        .card h3 {
            color: #60a5fa;
            margin-bottom: 10px;
        }
        .card p {
            color: #cbd5e1;
            font-size: 0.9em;
            line-height: 1.6;
        }
        button {
            background: #3b82f6;
            color: white;
            border: none;
            padding: 10px 20px;
            border-radius: 5px;
            cursor: pointer;
            margin-top: 10px;
            transition: background 0.3s;
            width: 100%;
        }
        button:hover {
            background: #2563eb;
        }
        .section {
            margin-bottom: 40px;
        }
        .section h2 {
            color: #60a5fa;
            margin-bottom: 20px;
            border-left: 3px solid #60a5fa;
            padding-left: 10px;
        }
        #output {
            background: rgba(15, 23, 42, 0.8);
            border: 1px solid #334155;
            border-radius: 5px;
            padding: 15px;
            min-height: 100px;
            margin-top: 20px;
            overflow-y: auto;
            max-height: 400px;
            font-family: 'Courier New', monospace;
            font-size: 0.85em;
        }
        .status {
            padding: 10px;
            border-radius: 5px;
            margin-bottom: 10px;
        }
        .status.success { background: #10b981; }
        .status.error { background: #ef4444; }
        .status.info { background: #3b82f6; }
    </style>
</head>
<body>
    <div class="container">
        <header>
            <h1>🚀 Acode Dev Toolkit</h1>
            <p class="version">Version 3.0.0 | Advanced Development Environment</p>
        </header>

        <div class="section">
            <h2>🤖 AI Nástroje</h2>
            <div class="grid">
                <div class="card">
                    <h3>📊 AI Analýza</h3>
                    <p>Analyzuje strukturu a kvalitu vašeho kódu pomocí AI</p>
                    <button onclick="runCommand('analyze')">Spustit analýzu</button>
                </div>
                <div class="card">
                    <h3>🔧 AI AutoFix</h3>
                    <p>Automaticky opravuje chyby a vylepšuje kód</p>
                    <button onclick="runCommand('autofix')">Spustit opravu</button>
                </div>
                <div class="card">
                    <h3>👁️ Watch Mode</h3>
                    <p>Sleduje změny v projektu a spouští analýzu</p>
                    <button onclick="runCommand('watch')">Aktivovat watch</button>
                </div>
            </div>
        </div>

        <div class="section">
            <h2>📁 Správa Projektů</h2>
            <div class="grid">
                <div class="card">
                    <h3>📝 Nový Projekt</h3>
                    <p>Vytvoří nový projekt ze šablony</p>
                    <button onclick="runCommand('new-project')">Vytvořit projekt</button>
                </div>
                <div class="card">
                    <h3>📈 Statistiky</h3>
                    <p>Zobrazí statistiky aktuálního projektu</p>
                    <button onclick="runCommand('stats')">Zobrazit stats</button>
                </div>
                <div class="card">
                    <h3>🔄 Aktualizace</h3>
                    <p>Aktualizuje Acode Dev Toolkit</p>
                    <button onclick="runCommand('update')">Aktualizovat</button>
                </div>
            </div>
        </div>

        <div class="section">
            <h2>📡 Výstup</h2>
            <div id="output">Čeká se na příkaz...</div>
        </div>
    </div>

    <script>
        async function runCommand(cmd) {
            const output = document.getElementById('output');
            output.innerHTML = '<div class="status info">⏳ Zpracování...</div>';
            
            try {
                const response = await fetch('/api/' + cmd, { method: 'POST' });
                const data = await response.json();
                
                if (data.success) {
                    output.innerHTML = `<div class="status success">✓ ${data.message}</div><pre>${data.output || ''}</pre>`;
                } else {
                    output.innerHTML = `<div class="status error">✗ ${data.message}</div>`;
                }
            } catch (error) {
                output.innerHTML = `<div class="status error">✗ Chyba komunikace: ${error.message}</div>`;
            }
        }
    </script>
</body>
</html>
HTML
}

while true; do
    {
        echo -e "HTTP/1.1 200 OK\r"
        echo -e "Content-Type: text/html; charset=utf-8\r"
        echo -e "Connection: close\r"
        echo -e "\r"
        html_content
    } | nc -l -p "$PORT" 2>/dev/null || sleep 1
done
WEB_EOF
    chmod +x "${BASE}/web/server.sh"
    
    log_success "Web GUI vytvořen"
}

# ============================================================================
# VYTVOŘENÍ TUI MENU
# ============================================================================
create_tui_menu() {
    log_info "Vytváření interaktivního TUI menu..."
    
    cat > "${BASE}/gui/tui.sh" << 'TUI_EOF'
#!/usr/bin/env bash
source "${ACODE_DEV_HOME}/core/env.sh"

while true; do
    CHOICE=$(dialog --clear --title "Acode Dev Toolkit v3.0" \
        --menu "Vyberte akci" 20 70 14 \
        1 "🤖 AI Analýza projektu" \
        2 "🔧 AI AutoFix - Automatické opravy" \
        3 "👁️  Watch Mode - Sledovat změny" \
        4 "📁 Nový projekt ze šablony" \
        5 "📊 Statistiky projektu" \
        6 "🌐 Web GUI (port 8686)" \
        7 "🔌 Správa pluginů" \
        8 "📝 Generovat report" \
        9 "🔄 Aktualizovat toolkit" \
        10 "🛠️  Nastavení AI" \
        11 "📖 Zobrazit dokumentaci" \
        12 "🩺 Diagnostika systému" \
        0 "🚪 Ukončit" 3>&1 1>&2 2>&3)
    
    case $CHOICE in
        1)
            PROJECT="${1:-.}"
            bash "${ACODE_DEV_HOME}/ai/ai_analyze.sh" "$PROJECT"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        2)
            bash "${ACODE_DEV_HOME}/ai/ai_autofix.sh"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        3)
            PROJECT="${1:-.}"
            bash "${ACODE_DEV_HOME}/watcher/watch_ai.sh" "$PROJECT"
            ;;
        4)
            bash "${ACODE_DEV_HOME}/utils/setup_project.sh"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        5)
            bash "${ACODE_DEV_HOME}/utils/stats.sh"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        6)
            PORT=$(dialog --inputbox "Zadejte port (výchozí 8686):" 8 50 "8686" 3>&1 1>&2 2>&3)
            bash "${ACODE_DEV_HOME}/web/server.sh" "$PORT"
            ;;
        7)
            bash "${ACODE_DEV_HOME}/utils/plugin_manager.sh"
            ;;
        8)
            bash "${ACODE_DEV_HOME}/utils/generate_report.sh"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        9)
            bash "${ACODE_DEV_HOME}/utils/update.sh"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        10)
            bash "${ACODE_DEV_HOME}/utils/configure_ai.sh"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        11)
            less "${ACODE_DEV_HOME}/README.md"
            ;;
        12)
            bash "${ACODE_DEV_HOME}/utils/doctor.sh"
            read -p "Stiskněte Enter pro pokračování..."
            ;;
        0)
            clear
            echo "[✓] Acode Dev Toolkit vypnut"
            exit 0
            ;;
        *)
            dialog --msgbox "Neplatná volba" 5 30
            ;;
    esac
done
TUI_EOF
    chmod +x "${BASE}/gui/tui.sh"
    
    log_success "TUI menu vytvořeno"
}

# ============================================================================
# VYTVOŘENÍ UTILITY SKRIPTŮ
# ============================================================================
create_utils() {
    log_info "Vytváření utility skriptů..."
    
    # setup_project.sh
    cat > "${BASE}/utils/setup_project.sh" << 'SETUP_EOF'
#!/usr/bin/env bash
source "${ACODE_DEV_HOME}/core/env.sh"

echo "[*] Vytváření nového projektu ze šablony..."
echo "Dostupné šablony:"
select template in "JavaScript" "Python" "HTML/CSS"; do
    case $template in
        JavaScript)
            mkdir -p "${HOME}/muj_projekt"
            cat > "${HOME}/muj_projekt/package.json" << 'JSON'
{
  "name": "muj-projekt",
  "version": "1.0.0",
  "description": "Projekt vytvořený Acode Dev Toolkit",
  "main": "src/main.js",
  "scripts": {
    "start": "node src/main.js",
    "test": "echo \"No tests yet\""
  }
}
JSON
            mkdir -p "${HOME}/muj_projekt/src"
            cat > "${HOME}/muj_projekt/src/main.js" << 'JS'
console.log("🚀 Acode Dev Toolkit - JavaScript projekt");
JS
            echo "[✓] JavaScript projekt vytvořen"
            break
            ;;
        Python)
            mkdir -p "${HOME}/muj_projekt/src"
            cat > "${HOME}/muj_projekt/src/main.py" << 'PY'
#!/usr/bin/env python3
print("🚀 Acode Dev Toolkit - Python projekt")
PY
            echo "[✓] Python projekt vytvořen"
            break
            ;;
        HTML/CSS)
            mkdir -p "${HOME}/muj_projekt/src"
            cat > "${HOME}/muj_projekt/src/index.html" << 'HTML'
<!DOCTYPE html>
<html lang="cs">
<head>
    <meta charset="UTF-8">
    <title>Acode Dev Toolkit - HTML Projekt</title>
</head>
<body>
    <h1>🚀 Acode Dev Toolkit - HTML Projekt</h1>
</body>
</html>
HTML
            echo "[✓] HTML projekt vytvořen"
            break
            ;;
    esac
done
SETUP_EOF
    chmod +x "${BASE}/utils/setup_project.sh"
    
    # stats.sh
    cat > "${BASE}/utils/stats.sh" << 'STATS_EOF'
#!/usr/bin/env bash
source "${ACODE_DEV_HOME}/core/env.sh"

PROJECT="${1:-.}"
if [ ! -d "$PROJECT" ]; then
    echo "[✗] Projekt neexistuje: $PROJECT"
    exit 1
fi

echo "[*] Statistiky projektu: $PROJECT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Velikost:     $(du -sh "$PROJECT" | cut -f1)"
echo "Počet souborů: $(find "$PROJECT" -type f | wc -l)"
echo "Počet adresářů: $(find "$PROJECT" -type d | wc -l)"
echo "JS soubory:   $(find "$PROJECT" -name "*.js" | wc -l)"
echo "Python soubory: $(find "$PROJECT" -name "*.py" | wc -l)"
echo "HTML soubory: $(find "$PROJECT" -name "*.html" | wc -l)"
STATS_EOF
    chmod +x "${BASE}/utils/stats.sh"
    
    # update.sh
    cat > "${BASE}/utils/update.sh" << 'UPDATE_EOF'
#!/usr/bin/env bash
source "${ACODE_DEV_HOME}/core/env.sh"

echo "[*] Aktualizuji Acode Dev Toolkit..."
cd "${ACODE_DEV_HOME}"
git pull origin main 2>/dev/null || echo "[⚠] Git pull selhalo"
chmod +x "${ACODE_DEV_HOME}"/**/*.sh
echo "[✓] Toolkit aktualizován"
UPDATE_EOF
    chmod +x "${BASE}/utils/update.sh"
    
    # doctor.sh
    cat > "${BASE}/utils/doctor.sh" << 'DOCTOR_EOF'
#!/usr/bin/env bash
echo "[*] Diagnostika systému Acode Dev Toolkit"
echo "━━━━