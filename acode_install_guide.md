# 🚀 ACODE DEV TOOLKIT v3.0 - INSTALAČNÍ PRŮVODCE

## 📋 PŘED INSTALACÍ

### Systémové Požadavky
- **Linux/Termux/WSL** s bash 4+
- **RAM**: Minimálně 512 MB (1 GB s AI)
- **Disk**: 500 MB volného místa
- **Připojení**: Internet pro stahování

### Kontrola Prostředí
```bash
# Zkontroluj verzi bash
bash --version

# Zkontroluj OS
uname -a

# Zkontroluj dostupný prostor
df -h /home
```

---

## 🔧 INSTALACE - 4 JEDNODUCHÉ KROKY

### KROK 1: Stažení Instalátoru

#### Termux (Android)
```bash
# Otevři Termux aplikaci
# Nainstaluj git
pkg install -y git

# Klonuj repository
git clone https://github.com/Fatalerorr69/acode-dev-tools.git
cd acode-dev-tools
chmod +x install.sh
```

#### Linux (Debian/Ubuntu)
```bash
git clone https://github.com/Fatalerorr69/acode-dev-tools.git
cd acode-dev-tools
chmod +x install.sh
```

#### WSL (Windows Subsystem for Linux)
```bash
# V Windows PowerShell/CMD
wsl

# V WSL terminálu
git clone https://github.com/Fatalerorr69/acode-dev-tools.git
cd acode-dev-tools
chmod +x install.sh
```

---

### KROK 2: Spuštění Instalátoru

```bash
# Základní instalace (bez AI)
bash install.sh

# S AI (Ollama)
bash install.sh --with-ai

# Úplná instalace (AI + pluginy)
bash install.sh --full
```

**Očekávaná doba**: 
- Bez AI: 3-5 minut
- S AI: 5-15 minut (závislé na internetu)

---

### KROK 3: Ověření Instalace

```bash
# Zkontroluj diagnostiku
bash ~/acode-dev-tools/utils/doctor.sh

# Měl by zobrazit:
# ✓ git OK
# ✓ curl OK
# ✓ dialog OK
# ✓ nodejs OK
# ✓ npm OK
# [*] ollama - optional
```

---

### KROK 4: První Spuštění

```bash
# Aktivuj alias
source ~/.bashrc  # nebo ~/.zshrc

# Spusť hlavní menu
ai

# Nebo přímo web GUI
bash ~/acode-dev-tools/web/server.sh
# Otevři: http://localhost:8686
```

---

## 🎮 POUŽÍVÁNÍ - PRAKTICKÉ PŘÍKLADY

### Analýza Projektu
```bash
# Ve svém projektu
cd ~/muj_projekt

# Spusť analýzu
bash ~/acode-dev-tools/ai/ai_analyze.sh .

# Nebo z menu
ai  # → Vyber "🤖 AI Analýza projektu"
```

### Vytvoření Nového Projektu
```bash
# Otevři menu
ai

# Vyber "📁 Nový projekt ze šablony"
# Vyber typ: JavaScript/Python/HTML
# Projekt se vytvoří v ~/muj_projekt
```

### Watch Mode (Automatické sledování)
```bash
cd ~/muj_projekt
bash ~/acode-dev-tools/watcher/watch_ai.sh .

# Nyní se bude projekt analyzovat
# pokaždé, když uložíš změnu
```

### Automatické Opravy
```bash
cd ~/muj_projekt

# Vytvoří backup: .ai_backup_<timestamp>
# Pokusí se opravit kód
bash ~/acode-dev-tools/ai/ai_autofix.sh

# Zkontroluj výsledek:
# - Přijmi změny: git add .
# - Vrať se: rm -rf . && tar -xzf .ai_backup_*/
```

---

## 🌐 WEB GUI - SPUŠTĚNÍ A POUŽITÍ

### Start Web serveru
```bash
# Výchozí port 8686
bash ~/acode-dev-tools/web/server.sh

# Vlastní port
bash ~/acode-dev-tools/web/server.sh 9000

# V prohlížeči otevři:
# http://localhost:8686
# nebo na vzdáleném počítači:
# http://<IP_ADDRESS>:8686
```

### Dostupné Akce v Web GUI
- 🤖 **AI Analýza** - Analyzuje kód
- 🔧 **AI AutoFix** - Opravuje chyby
- 👁️ **Watch Mode** - Sleduje změny
- 📁 **Nový Projekt** - Ze šablony
- 📊 **Statistiky** - Info o projektu
- 🌐 **Web GUI** - Tento interface
- 🔌 **Pluginy** - Správa pluginů
- 📝 **Reporty** - Export analýz
- 🔄 **Update** - Aktualizace
- 🛠️ **Nastavení AI** - Konfigurace
- 📖 **Docs** - Dokumentace
- 🩺 **Diagnostika** - Systémové info

---

## 🔌 PLUGINY - INSTALACE A SPRÁVA

### Vestavěné Pluginy
```bash
# Android Helper (ADB, APK)
bash ~/acode-dev-tools/plugins/android_helper/plugin.sh

# Backup & Restore
bash ~/acode-dev-tools/plugins/backup/plugin.sh backup

# CI Runner (npm test)
bash ~/acode-dev-tools/plugins/ci/plugin.sh

# Lint (ESLint, flake8)
bash ~/acode-dev-tools/plugins/lint/plugin.sh

# Dashboard (Flask)
bash ~/acode-dev-tools/plugins/dashboard/plugin.sh
```

### Vlastní Plugin
```bash
# 1. Vytvoř plugin soubor
mkdir -p ~/acode-dev-tools/plugins/my_plugin
cat > ~/acode-dev-tools/plugins/my_plugin/plugin.sh << 'EOF'
#!/usr/bin/env bash
acode_plugin_meta() {
    echo '{"name":"my_plugin","version":"1.0"}'
}
acode_plugin_init() {
    mkdir -p "${WORKDIR}/plugins/my_plugin/data"
}
acode_plugin_run() {
    echo "My plugin action: $1"
}
EOF

# 2. Udělej spustitelný
chmod +x ~/acode-dev-tools/plugins/my_plugin/plugin.sh

# 3. Použij z TUI menu
ai  # → Vyber "🔌 Správa pluginů"
```

---

## ⚙️ KONFIGURACE

### Hlavní Config Soubor
```bash
# Edituj konfiguraci
nano ~/acode-dev-tools/config/config.env

# Dostupné proměnné:
# AI_MODEL_LIGHT=phi         # Rychlý model
# AI_MODEL_FULL=codellama    # Kvalitní model
# WEB_PORT=8686              # Web GUI port
# LOG_LEVEL=info             # info/debug/quiet
# AI_TIMEOUT=30              # Timeout AI operací (sec)
```

### AI Konfigurace
```bash
# Edituj AI nastavení
nano ~/acode-dev-tools/config/ai_config.env

# Dostupné modely:
# - phi (1.4 GB) - Nejrychlejší
# - codellama:7b (4 GB) - Nejkvalitnější
# - neural-chat (4.7 GB) - Pro Chat
# - mistral (4.4 GB) - Universální
```

### Custom AI Model
```bash
# Stáhni vlastní model
ollama pull mistral

# Přidej do config
echo 'CUSTOM_MODEL=mistral' >> ~/acode-dev-tools/config/ai_config.env

# Použij v analýze
ACODE_MODEL=mistral bash ~/acode-dev-tools/ai/ai_analyze.sh
```

---

## 🆘 TROUBLESHOOTING

### Problem: "Command not found: ai"
```bash
# Řešení 1: Reload shell
source ~/.bashrc
# nebo
source ~/.zshrc

# Řešení 2: Manuální cesta
bash ~/acode-dev-tools/gui/tui.sh
```

### Problem: "ollama: command not found"
```bash
# Instaluj Ollama
bash ~/acode-dev-tools/ai/install_ai.sh

# Nebo manuálně
curl -fsSL https://ollama.ai/install.sh | sh
```

### Problem: "inotifywait: command not found"
```bash
# Linux
sudo apt install inotify-tools

# Termux
pkg install inotify-tools
```

### Problem: "Permission denied" při spuštění
```bash
# Oprav oprávnění
chmod +x ~/acode-dev-tools/**/*.sh
bash ~/acode-dev-tools/utils/doctor.sh
```

### Problem: Web GUI neodpovídá
```bash
# Zkontroluj port
netstat -tlnp | grep 8686

# Kill existující proces
pkill -f "server.sh"

# Spusť znovu na jiném portu
bash ~/acode-dev-tools/web/server.sh 9000
```

### Problem: AI časový limit vypršel
```bash
# Zvětši timeout
nano ~/acode-dev-tools/config/ai_config.env
# Změní: AI_TIMEOUT=60  (na 60 sekund)

# Nebo použij rychlejší model
ACODE_MODEL=phi bash ~/acode-dev-tools/ai/ai_analyze.sh
```

---

## 📊 PŘÍKAZY REFERENCE

### Z Příkazové Řádky

```bash
# Analýza
bash ~/acode-dev-tools/ai/ai_analyze.sh .

# AutoFix
bash ~/acode-dev-tools/ai/ai_autofix.sh

# Watch mode
bash ~/acode-dev-tools/watcher/watch_ai.sh .

# Statistiky
bash ~/acode-dev-tools/utils/stats.sh .

# Nový projekt
bash ~/acode-dev-tools/utils/setup_project.sh

# Diagnostika
bash ~/acode-dev-tools/utils/doctor.sh

# Aktualizace
bash ~/acode-dev-tools/utils/update.sh
```

### Z TUI Menu

```bash
ai              # Otevři menu
```

Pak vyber:
- 1 = AI Analýza
- 2 = AI AutoFix
- 3 = Watch Mode
- 4 = Nový projekt
- 5 = Statistiky
- 6 = Web GUI
- 7 = Pluginy
- 8 = Reporty
- 9 = Update
- 10 = Nastavení AI
- 11 = Dokumentace
- 12 = Diagnostika
- 0 = Exit

### Web GUI

```
http://localhost:8686
- AI Analýza
- AI AutoFix
- Watch Mode
- Nový projekt
- Statistiky
- Web GUI
- Pluginy
- Reporty
- Update
```

---

## 🔐 BEZPEČNOST

### Doporučení
1. **Backup před AutoFix**: Automatické, ale ověř v `.ai_backup_*/`
2. **Git integration**: Ulož změny před analýzou
3. **Secrets**: Neukládej API klíče v projektu
4. **Backup config**: `tar -czf config-backup.tar.gz ~/acode-dev-tools/config/`

### Bezpečnostní Skenování
```bash
# Hledej potenciální bezpečnostní problémy
grep -r "password\|token\|secret\|api_key" . --include="*.js" --include="*.py"

# Nebo automaticky
bash ~/acode-dev-tools/utils/security_scan.sh
```

---

## 📈 BEST PRACTICES

1. **Denní workflow**:
   ```bash
   ai              # Otevři menu
   # → Vyber "📁 Nový projekt" → JS
   # → Vyber "📊 Statistiky"
   # → Vyber "👁️ Watch Mode"
   ```

2. **S AI asistentem**:
   ```bash
   bash ~/acode-dev-tools/ai/ai_analyze.sh .
   # Přečti návrhy
   bash ~/acode-dev-tools/ai/ai_autofix.sh
   # Zkontroluj výsledky
   git diff
   ```

3. **CI/CD pipeline**:
   ```bash
   bash ~/acode-dev-tools/plugins/ci/plugin.sh ~/muj_projekt
   bash ~/acode-dev-tools/plugins/lint/plugin.sh ~/muj_projekt
   ```

---

## 📚 DALŠÍ INFORMACE

- **GitHub**: https://github.com/Fatalerorr69/acode-dev-tools
- **Dokumentace**: `bash ~/acode-dev-tools/utils/show_docs.sh`
- **Issues**: GitHub Issues
- **Support**: Community chat

---

## ✅ CHECKLIST PO INSTALACI

- [ ] Spustil jsem `ai` a viděl jsem menu
- [ ] Zkontroloval jsem diagnostiku (`doctor.sh`)
- [ ] Vytvořil jsem test projekt (JS/Python/HTML)
- [ ] Spustil jsem Web GUI na `localhost:8686`
- [ ] Otestoval jsem AI analýzu
- [ ] Konfigurace AI (myš model a timeout)
- [ ] Přidal jsem vlastní plugin

---

**Hotovo! 🎉 Nyní jsi připraven používat Acode Dev Toolkit v3.0!**