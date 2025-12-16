#!/usr/bin/env bash
# =============================================================================
# Starko Workspace - Android Module Installer
# Instalace ADB, Fastboot a Android nástrojů
# =============================================================================

set -euo pipefail

# Načtení centrální konfigurace
CONFIG_LIB="${STARKO_INSTALL_DIR:-/opt/starko-workspace}/lib/config.sh"
if [[ -f "$CONFIG_LIB" ]]; then
    source "$CONFIG_LIB"
    starko_check_initialized
else
    echo "CHYBA: Config library nenalezena"
    exit 1
fi

# --- Konfigurace modulu ---
MODULE_NAME="android"
MODULE_DIR=$(starko_get_module_path "$MODULE_NAME")
MODULE_DATA=$(starko_get_data_path "$MODULE_NAME")

# --- Funkce ---
detect_android_tools() {
    starko_info "Detekce Android nástrojů..."
    
    local adb_version=""
    local fastboot_version=""
    
    if starko_command_exists adb; then
        adb_version=$(adb --version 2>&1 | head -n1)
        starko_info "Nalezeno ADB: $adb_version"
    else
        starko_warn "ADB není nainstalováno"
    fi
    
    if starko_command_exists fastboot; then
        fastboot_version=$(fastboot --version 2>&1 | head -n1)
        starko_info "Nalezeno Fastboot: $fastboot_version"
    else
        starko_warn "Fastboot není nainstalováno"
    fi
}

install_platform_tools() {
    starko_info "Instalace Android Platform Tools..."
    
    case "$(starko_detect_os)" in
        ubuntu|debian|raspbian)
            apt-get update
            apt-get install -y android-tools-adb android-tools-fastboot
            ;;
        fedora|centos|rhel)
            dnf install -y android-tools
            ;;
        arch|manjaro)
            pacman -S --noconfirm android-tools
            ;;
        *)
            # Ruční instalace z Google
            starko_warn "Instaluji z Google SDK..."
            install_from_google_sdk
            ;;
    esac
    
    starko_info "Platform Tools nainstalovány ✓"
}

install_from_google_sdk() {
    local platform_tools_url=""
    local os_type=$(uname -s | tr '[:upper:]' '[:lower:]')
    
    case "$os_type" in
        linux)
            platform_tools_url="https://dl.google.com/android/repository/platform-tools-latest-linux.zip"
            ;;
        darwin)
            platform_tools_url="https://dl.google.com/android/repository/platform-tools-latest-darwin.zip"
            ;;
        *)
            starko_error "Nepodporovaný systém pro Google SDK"
            return 1
            ;;
    esac
    
    local tmp_dir=$(mktemp -d)
    cd "$tmp_dir"
    
    wget "$platform_tools_url" -O platform-tools.zip
    unzip platform-tools.zip
    
    mkdir -p "$MODULE_DIR/bin"
    cp platform-tools/* "$MODULE_DIR/bin/"
    
    # Symlinky
    ln -sf "$MODULE_DIR/bin/adb" /usr/local/bin/adb
    ln -sf "$MODULE_DIR/bin/fastboot" /usr/local/bin/fastboot
    
    cd -
    rm -rf "$tmp_dir"
}

setup_udev_rules() {
    starko_info "Nastavuji udev pravidla pro Android zařízení..."
    
    cat > /etc/udev/rules.d/51-android.rules <<'EOF'
# Android Device Rules
SUBSYSTEM=="usb", ATTR{idVendor}=="18d1", MODE="0666", GROUP="plugdev"  # Google
SUBSYSTEM=="usb", ATTR{idVendor}=="04e8", MODE="0666", GROUP="plugdev"  # Samsung
SUBSYSTEM=="usb", ATTR{idVendor}=="0bb4", MODE="0666", GROUP="plugdev"  # HTC
SUBSYSTEM=="usb", ATTR{idVendor}=="22b8", MODE="0666", GROUP="plugdev"  # Motorola
SUBSYSTEM=="usb", ATTR{idVendor}=="0e79", MODE="0666", GROUP="plugdev"  # Archos
SUBSYSTEM=="usb", ATTR{idVendor}=="12d1", MODE="0666", GROUP="plugdev"  # Huawei
SUBSYSTEM=="usb", ATTR{idVendor}=="2717", MODE="0666", GROUP="plugdev"  # Xiaomi
SUBSYSTEM=="usb", ATTR{idVendor}=="2a45", MODE="0666", GROUP="plugdev"  # Meizu
SUBSYSTEM=="usb", ATTR{idVendor}=="0502", MODE="0666", GROUP="plugdev"  # Acer
SUBSYSTEM=="usb", ATTR{idVendor}=="0489", MODE="0666", GROUP="plugdev"  # Foxconn
EOF
    
    chmod 644 /etc/udev/rules.d/51-android.rules
    udevadm control --reload-rules
    udevadm trigger
    
    starko_info "Udev pravidla nastavena ✓"
}

create_helper_scripts() {
    starko_info "Vytvářím helper skripty..."
    
    mkdir -p "$MODULE_DIR/scripts"
    
    # Device info script
    cat > "$MODULE_DIR/scripts/device_info.sh" <<'EOF'
#!/usr/bin/env bash
source /opt/starko-workspace/lib/config.sh

if ! starko_command_exists adb; then
    starko_error "ADB není nainstalováno"
    exit 1
fi

starko_info "=== Informace o zařízení ==="

if ! adb devices | grep -q "device$"; then
    starko_error "Žádné zařízení není připojeno"
    exit 1
fi

echo ""
echo "Model:    $(adb shell getprop ro.product.model)"
echo "Značka:   $(adb shell getprop ro.product.brand)"
echo "Android:  $(adb shell getprop ro.build.version.release)"
echo "SDK:      $(adb shell getprop ro.build.version.sdk)"
echo "Sériové:  $(adb get-serialno)"
echo "Battery:  $(adb shell dumpsys battery | grep level)"
echo ""
EOF
    
    # ADB restart script
    cat > "$MODULE_DIR/scripts/adb_restart.sh" <<'EOF'
#!/usr/bin/env bash
source /opt/starko-workspace/lib/config.sh

starko_info "Restartuji ADB server..."
adb kill-server
sleep 1
adb start-server
starko_info "ADB server restartován ✓"
EOF
    
    # Fastboot detector
    cat > "$MODULE_DIR/scripts/fastboot_detect.sh" <<'EOF'
#!/usr/bin/env bash
source /opt/starko-workspace/lib/config.sh

starko_info "Detekuji Fastboot zařízení..."

if ! starko_command_exists fastboot; then
    starko_error "Fastboot není nainstalováno"
    exit 1
fi

devices=$(fastboot devices)
if [[ -z "$devices" ]]; then
    starko_warn "Žádná zařízení v Fastboot režimu"
    exit 1
fi

echo "$devices"
EOF
    
    # Install APK helper
    cat > "$MODULE_DIR/scripts/install_apk.sh" <<'EOF'
#!/usr/bin/env bash
source /opt/starko-workspace/lib/config.sh

if [[ $# -lt 1 ]]; then
    starko_error "Použití: $0 <cesta_k_apk>"
    exit 1
fi

APK_FILE="$1"

if [[ ! -f "$APK_FILE" ]]; then
    starko_error "Soubor neexistuje: $APK_FILE"
    exit 1
fi

starko_info "Instaluji APK: $APK_FILE"
adb install -r "$APK_FILE"
starko_info "APK nainstalováno ✓"
EOF
    
    chmod +x "$MODULE_DIR/scripts"/*.sh
    
    # Symlinky do /usr/local/bin
    ln -sf "$MODULE_DIR/scripts/device_info.sh" /usr/local/bin/starko-android-info
    ln -sf "$MODULE_DIR/scripts/adb_restart.sh" /usr/local/bin/starko-adb-restart
    ln -sf "$MODULE_DIR/scripts/fastboot_detect.sh" /usr/local/bin/starko-fastboot-detect
    ln -sf "$MODULE_DIR/scripts/install_apk.sh" /usr/local/bin/starko-apk-install
    
    starko_info "Helper skripty vytvořeny ✓"
}

create_gui_launcher() {
    starko_info "Vytvářím GUI launcher..."
    
    cat > "$MODULE_DIR/scripts/android_gui.py" <<'EOPY'
#!/usr/bin/env python3
import tkinter as tk
from tkinter import ttk, filedialog, messagebox, scrolledtext
import subprocess
import os
import sys

class AndroidGUI:
    def __init__(self, root):
        self.root = root
        self.root.title("Starko Android Toolkit")
        self.root.geometry("800x600")
        
        # Menu
        menubar = tk.Menu(root)
        root.config(menu=menubar)
        
        tools_menu = tk.Menu(menubar, tearoff=0)
        menubar.add_cascade(label="Nástroje", menu=tools_menu)
        tools_menu.add_command(label="ADB Restart", command=self.adb_restart)
        tools_menu.add_command(label="Device Info", command=self.device_info)
        tools_menu.add_separator()
        tools_menu.add_command(label="Konec", command=root.quit)
        
        # Notebook
        notebook = ttk.Notebook(root)
        notebook.pack(fill='both', expand=True, padx=5, pady=5)
        
        # Tab: Devices
        devices_frame = ttk.Frame(notebook)
        notebook.add(devices_frame, text="Zařízení")
        self.create_devices_tab(devices_frame)
        
        # Tab: Install
        install_frame = ttk.Frame(notebook)
        notebook.add(install_frame, text="Instalace APK")
        self.create_install_tab(install_frame)
        
        # Tab: Shell
        shell_frame = ttk.Frame(notebook)
        notebook.add(shell_frame, text="ADB Shell")
        self.create_shell_tab(shell_frame)
        
        # Status bar
        self.status = tk.Label(root, text="Připraveno", bd=1, relief=tk.SUNKEN, anchor=tk.W)
        self.status.pack(side=tk.BOTTOM, fill=tk.X)
    
    def create_devices_tab(self, parent):
        tk.Button(parent, text="Obnovit seznam zařízení", 
                 command=self.refresh_devices).pack(pady=5)
        
        self.devices_text = scrolledtext.ScrolledText(parent, height=20)
        self.devices_text.pack(fill='both', expand=True, padx=5, pady=5)
        
        self.refresh_devices()
    
    def create_install_tab(self, parent):
        tk.Label(parent, text="Vyber APK soubor:").pack(pady=5)
        
        frame = tk.Frame(parent)
        frame.pack(pady=5)
        
        self.apk_path = tk.StringVar()
        tk.Entry(frame, textvariable=self.apk_path, width=50).pack(side=tk.LEFT, padx=5)
        tk.Button(frame, text="Procházet", command=self.browse_apk).pack(side=tk.LEFT)
        
        tk.Button(parent, text="Instalovat APK", 
                 command=self.install_apk).pack(pady=10)
        
        self.install_output = scrolledtext.ScrolledText(parent, height=15)
        self.install_output.pack(fill='both', expand=True, padx=5, pady=5)
    
    def create_shell_tab(self, parent):
        tk.Label(parent, text="ADB Shell příkaz:").pack(pady=5)
        
        self.shell_input = tk.Entry(parent, width=60)
        self.shell_input.pack(pady=5)
        self.shell_input.bind('<Return>', lambda e: self.execute_shell())
        
        tk.Button(parent, text="Spustit", command=self.execute_shell).pack(pady=5)
        
        self.shell_output = scrolledtext.ScrolledText(parent, height=15)
        self.shell_output.pack(fill='both', expand=True, padx=5, pady=5)
    
    def run_command(self, cmd):
        try:
            result = subprocess.run(cmd, shell=True, capture_output=True, 
                                   text=True, timeout=30)
            return result.stdout + result.stderr
        except subprocess.TimeoutExpired:
            return "CHYBA: Příkaz vypršel (timeout)"
        except Exception as e:
            return f"CHYBA: {str(e)}"
    
    def adb_restart(self):
        self.status.config(text="Restartuji ADB...")
        output = self.run_command("adb kill-server && adb start-server")
        messagebox.showinfo("ADB Restart", output)
        self.status.config(text="Připraveno")
    
    def device_info(self):
        output = self.run_command("starko-android-info")
        messagebox.showinfo("Device Info", output)
    
    def refresh_devices(self):
        self.status.config(text="Načítám zařízení...")
        output = self.run_command("adb devices -l")
        self.devices_text.delete('1.0', tk.END)
        self.devices_text.insert('1.0', output)
        self.status.config(text="Připraveno")
    
    def browse_apk(self):
        filename = filedialog.askopenfilename(
            title="Vyber APK soubor",
            filetypes=[("APK files", "*.apk"), ("All files", "*.*")]
        )
        if filename:
            self.apk_path.set(filename)
    
    def install_apk(self):
        apk = self.apk_path.get()
        if not apk:
            messagebox.showerror("Chyba", "Nebyl vybrán APK soubor")
            return
        
        if not os.path.exists(apk):
            messagebox.showerror("Chyba", "Soubor neexistuje")
            return
        
        self.status.config(text="Instaluji APK...")
        output = self.run_command(f"adb install -r '{apk}'")
        self.install_output.delete('1.0', tk.END)
        self.install_output.insert('1.0', output)
        self.status.config(text="Připraveno")
    
    def execute_shell(self):
        cmd = self.shell_input.get()
        if not cmd:
            return
        
        self.status.config(text="Spouštím příkaz...")
        output = self.run_command(f"adb shell {cmd}")
        self.shell_output.insert('1.0', f"$ {cmd}\n{output}\n\n")
        self.shell_input.delete(0, tk.END)
        self.status.config(text="Připraveno")

if __name__ == "__main__":
    root = tk.Tk()
    app = AndroidGUI(root)
    root.mainloop()
EOPY
    
    chmod +x "$MODULE_DIR/scripts/android_gui.py"
    
    # Desktop launcher
    cat > /usr/share/applications/starko-android.desktop <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Starko Android Toolkit
Comment=Android ADB/Fastboot nástroje
Exec=python3 $MODULE_DIR/scripts/android_gui.py
Icon=phone
Terminal=false
Categories=Development;System;
EOF
    
    starko_info "GUI launcher vytvořen ✓"
}

setup_module_data() {
    starko_info "Nastavuji data adresáře..."
    
    mkdir -p "$MODULE_DATA"/{backups,apks,drivers,logs}
    
    # README
    cat > "$MODULE_DATA/README.md" <<EOF
# Starko Android Module Data

## Adresáře:

- **backups/** - Zálohy z Android zařízení
- **apks/** - APK soubory k instalaci
- **drivers/** - USB ovladače pro zařízení
- **logs/** - Logy z ADB/Fastboot operací

## Použití:

\`\`\`bash
# Info o zařízení
starko-android-info

# Restart ADB
starko-adb-restart

# Detekce fastboot
starko-fastboot-detect

# Instalace APK
starko-apk-install /path/to/app.apk

# GUI
starko-android-gui
\`\`\`
EOF
    
    chown -R "$(starko_get_sudo_user):$(starko_get_sudo_user)" "$MODULE_DATA"
}

# --- Hlavní instalace ---
main() {
    starko_ensure_root
    
    starko_info "=== Instalace Android modulu ==="
    
    mkdir -p "$MODULE_DIR"
    
    detect_android_tools
    install_platform_tools
    setup_udev_rules
    create_helper_scripts
    create_gui_launcher
    setup_module_data
    
    # Mark jako nainstalovaný
    starko_module_mark_installed "$MODULE_NAME"
    
    starko_info "=== Android modul nainstalován ✓ ==="
    starko_info ""
    starko_info "Příkazy:"
    starko_info "  starko-android-info    - Info o zařízení"
    starko_info "  starko-adb-restart     - Restart ADB"
    starko_info "  starko-fastboot-detect - Detekce fastboot"
    starko_info "  starko-apk-install     - Instalace APK"
    starko_info ""
    starko_info "GUI: Najdi v menu aplikací 'Starko Android Toolkit'"
}

main "$@"
