# Starko Workspace - Kompletní instalační průvodce

## 📋 Přehled

Starko Workspace je modulární systém pro správu různých nástrojů a prostředí. Všechny komponenty jsou integrovány a používají centrální konfiguraci.

## 🏗️ Struktura projektu

```
/opt/starko-workspace/          # Hlavní instalační adresář
├── bin/                        # Spustitelné soubory
│   └── starko                  # Hlavní příkaz
├── lib/                        # Knihovny
│   └── config.sh              # Centrální konfigurace
├── modules/                    # Moduly
│   ├── ai/                    # AI workspace
│   ├── android/               # Android nástroje
│   ├── docker/                # Docker prostředí
│   ├── starkos/               # Gaming OS
│   └── vnc/                   # VNC server
└── share/                      # Sdílená data

/etc/starko-workspace/          # Konfigurace
└── config.env                  # Hlavní konfigurace

/var/log/starko-workspace/      # Logy
└── *.log

~/.starko-workspace/            # Uživatelská data
├── config/                     # Lokální konfigurace
├── data/                       # Uživatelská data
└── cache/                      # Cache
```

## 📦 Instalace

### Krok 1: Příprava

```bash
# Stáhni instalátor
wget https://example.com/starko-installer.sh

# nebo git clone
git clone https://github.com/starko/workspace.git
cd workspace
```

### Krok 2: Spuštění instalátoru

```bash
# Spusť s sudo
sudo ./install.sh

# Nebo s vlastním adresářem
sudo STARKO_INSTALL_DIR=/opt/my-workspace ./install.sh
```

### Krok 3: Výběr modulů

Instalátor zobrazí menu pro výběr modulů:

- **AI Workspace** - Ollama, GPT4All, machine learning
- **Android Toolkit** - ADB, Fastboot, device management
- **Docker Environment** - Container management
- **StarkOS Gaming** - RetroArch, emulátory
- **UltraOS Tools** - Android FRP, flashování
- **VNC Remote Access** - Vzdálený přístup

### Krok 4: Dokončení

```bash
# Po instalaci:
starko status    # Zkontroluj stav
starko start     # Spusť služby
```

## 🔧 Použití

### Základní příkazy

```bash
# Hlavní příkaz
starko <akce>

Akce:
  start    - Spustí služby
  stop     - Zastaví služby
  restart  - Restartuje služby
  status   - Zobrazí stav
  config   - Edituj konfiguraci
  logs     - Zobraz logy
  update   - Aktualizuj systém
```

### Moduly

#### Android Toolkit

```bash
# Info o zařízení
starko-android-info

# Restart ADB serveru
starko-adb-restart

# Instalace APK
starko-apk-install app.apk

# GUI
python3 /opt/starko-workspace/modules/android/scripts/android_gui.py
```

#### AI Workspace

```bash
# Spusť Ollama
starko-ai start

# Chat s modelem
ollama run llama3

# Python s AI knihovnami
source /opt/starko-workspace/modules/ai/venv/bin/activate
python3
>>> import torch
```

#### Docker

```bash
# Spusť container
starko-docker run ubuntu

# Seznam containerů
starko-docker ps

# Compose
starko-docker compose up
```

## ⚙️ Konfigurace

### Globální konfigurace

```bash
# Edituj hlavní config
sudo nano /etc/starko-workspace/config.env
```

Příklad config.env:
```bash
STARKO_ENABLE_AI=true
STARKO_ENABLE_ANDROID=true
STARKO_WEB_PORT=8080
STARKO_VNC_PORT=5900
```

### Uživatelská konfigurace

```bash
# Lokální nastavení
nano ~/.starko-workspace/config/user.conf
```

## 🔍 Řešení problémů

### Logy

```bash
# Zobraz všechny logy
starko logs

# Konkrétní modul
tail -f /var/log/starko-workspace/android.log

# Systemd journal
journalctl -u starko-workspace
```

### Časté problémy

#### ADB nevidí zařízení

```bash
# Restart ADB
starko-adb-restart

# Zkontroluj udev pravidla
ls -la /etc/udev/rules.d/51-android.rules

# Reload udev
sudo udevadm control --reload-rules
sudo udevadm trigger
```

#### Služba se nespouští

```bash
# Zkontroluj stav
systemctl status starko-workspace

# Zkontroluj závislosti
systemctl list-dependencies starko-workspace

# Restart
sudo systemctl restart starko-workspace
```

#### Chybějící oprávnění

```bash
# Přidej uživatele do skupiny
sudo usermod -aG plugdev $USER
sudo usermod -aG docker $USER

# Odhlásit/přihlásit pro aplikaci změn
```

## 🔄 Aktualizace

```bash
# Automatická aktualizace
sudo starko update

# Nebo manuálně
cd /opt/starko-workspace
sudo git pull
sudo ./update.sh
```

## 🗑️ Odinstalace

```bash
# Kompletní odinstalace
sudo /opt/starko-workspace/uninstall.sh

# Zachování dat
sudo /opt/starko-workspace/uninstall.sh --keep-data
```

## 📝 Vytvoření vlastního modulu

### Struktura modulu

```
modules/my-module/
├── install.sh          # Instalační skript
├── uninstall.sh        # Odinstalační skript
├── config.conf         # Konfigurace
├── scripts/            # Skripty
│   └── main.sh
└── README.md           # Dokumentace
```

### install.sh šablona

```bash
#!/usr/bin/env bash
source /opt/starko-workspace/lib/config.sh

MODULE_NAME="my-module"
MODULE_DIR=$(starko_get_module_path "$MODULE_NAME")

install_my_module() {
    starko_info "Instaluji můj modul..."
    
    # Tvoje instalace zde
    
    starko_module_mark_installed "$MODULE_NAME"
    starko_info "Modul nainstalován ✓"
}

install_my_module
```

### Registrace modulu

```bash
# Přidej do hlavního instalátoru
echo "my-module" >> /opt/starko-workspace/modules/available.list
```

## 🔐 Bezpečnost

### Oprávnění

- Instalace vyžaduje `sudo`
- Konfigurace je chráněná (600)
- Logy jsou přístupné jen pro admina
- Uživatelská data jsou oddělená

### Doporučení

```bash
# Pravidelné aktualizace
sudo starko update

# Záloha konfigurace
sudo cp -r /etc/starko-workspace /backup/

# Kontrola integrity
sudo starko verify
```

## 📚 Reference

### Proměnné prostředí

```bash
STARKO_INSTALL_DIR    # Instalační adresář
STARKO_CONFIG_DIR     # Konfigurace
STARKO_LOG_DIR        # Logy
STARKO_DATA_DIR       # Data
STARKO_DEBUG=1        # Debug režim
```

### Exit kódy

- `0` - Úspěch
- `1` - Obecná chyba
- `2` - Chybí oprávnění
- `3` - Chybějící závislost
- `4` - Konfigurační chyba

## 🆘 Podpora

### Kontakt

- GitHub: https://github.com/starko/workspace
- Issues: https://github.com/starko/workspace/issues
- Dokumentace: https://docs.starko-workspace.com

### Debug režim

```bash
# Spusť s debug výstupem
STARKO_DEBUG=1 sudo ./install.sh

# nebo
sudo ./install.sh --debug
```

## 📄 Licence

MIT License - viz LICENSE soubor

---

**Verze:** 2.0  
**Datum:** 2025-01-XX  
**Autor:** Starko Development Team
