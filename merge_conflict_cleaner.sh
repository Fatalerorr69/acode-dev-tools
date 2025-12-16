#!/usr/bin/env bash
# =============================================================================
# Merge Conflict Cleaner
# Automaticky vyčistí git merge konflikty ve všech souborech
# =============================================================================

set -euo pipefail

# Barvy
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Statistiky
TOTAL_FILES=0
CLEANED_FILES=0
ERRORS=0

log_info() { echo -e "${GREEN}[INFO]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

# Funkce pro čištění konfliktu
clean_conflict() {
    local file=$1
    local strategy=${2:-keep_head}
    
    if [[ ! -f "$file" ]]; then
        log_error "Soubor neexistuje: $file"
        return 1
    fi
    
    # Backup
    cp "$file" "${file}.backup"
    
    case "$strategy" in
        keep_head)
            # Ponechá HEAD verzi (první část konfliktu)
            sed -i '/^<<<<<<< HEAD$/,/^=======/!b;/^<<<<<<< HEAD$/d;/^=======$/d;/^>>>>>>> /d' "$file"
            ;;
        keep_incoming)
            # Ponechá incoming verzi (druhá část konfliktu)
            sed -i '/^<<<<<<< HEAD$/,/^>>>>>>> /c\
' "$file"
            sed -i '/^<<<<<<< HEAD$/,/^=======$/d' "$file"
            sed -i '/^>>>>>>> /d' "$file"
            ;;
        keep_both)
            # Ponechá obě verze, odstraní jen markery
            sed -i '/^<<<<<<< HEAD$/d;/^=======$/d;/^>>>>>>> /d' "$file"
            ;;
        interactive)
            # Interaktivní režim
            echo "Conflict v souboru: $file"
            echo "1) Ponechat HEAD"
            echo "2) Ponechat incoming"
            echo "3) Ponechat obě"
            echo "4) Přeskočit"
            read -p "Volba: " choice
            case "$choice" in
                1) clean_conflict "$file" "keep_head" ;;
                2) clean_conflict "$file" "keep_incoming" ;;
                3) clean_conflict "$file" "keep_both" ;;
                4) return 0 ;;
                *) log_warn "Neplatná volba, přeskakuji"; return 0 ;;
            esac
            return $?
            ;;
        *)
            log_error "Neznámá strategie: $strategy"
            return 1
            ;;
    esac
    
    # Kontrola, zda byly konflikty vyřešeny
    if grep -q "^<<<<<<< HEAD$" "$file" || \
       grep -q "^=======$" "$file" || \
       grep -q "^>>>>>>> " "$file"; then
        log_warn "Soubor stále obsahuje conflict markery: $file"
        return 1
    fi
    
    log_info "Vyčištěno: $file"
    return 0
}

# Detekce souborů s konflikty
find_conflicts() {
    local dir=${1:-.}
    
    find "$dir" -type f \( -name "*.sh" -o -name "*.py" -o -name "*.txt" -o -name "*.md" \) \
        -exec grep -l "^<<<<<<< HEAD$" {} \;
}

# Hlavní funkce
main() {
    local strategy="keep_head"
    local directory="."
    local interactive=false
    
    # Parsování argumentů
    while [[ $# -gt 0 ]]; do
        case $1 in
            -s|--strategy)
                strategy="$2"
                shift 2
                ;;
            -d|--directory)
                directory="$2"
                shift 2
                ;;
            -i|--interactive)
                interactive=true
                shift
                ;;
            -h|--help)
                cat << EOF
Použití: $0 [OPTIONS]

Automaticky vyčistí git merge konflikty.

Možnosti:
  -s, --strategy STRATEGY   Strategie (keep_head, keep_incoming, keep_both)
  -d, --directory DIR       Adresář ke skenování (výchozí: .)
  -i, --interactive         Interaktivní režim
  -h, --help               Zobrazí tuto nápovědu

Strategie:
  keep_head      - Ponechá verzi z HEAD (výchozí)
  keep_incoming  - Ponechá příchozí verzi
  keep_both      - Ponechá obě verze bez markerů

Příklady:
  $0                           # Vyčistí všechny konflikty (keep_head)
  $0 -s keep_both             # Ponechá obě verze
  $0 -d /path/to/repo         # Vyčistí konkrétní adresář
  $0 -i                       # Interaktivní režim

EOF
                exit 0
                ;;
            *)
                log_error "Neznámý parametr: $1"
                exit 1
                ;;
        esac
    done
    
    if [[ "$interactive" == true ]]; then
        strategy="interactive"
    fi
    
    log_info "=== Merge Conflict Cleaner ==="
    log_info "Adresář: $directory"
    log_info "Strategie: $strategy"
    log_info ""
    
    # Hledání konfliktů
    log_info "Hledám soubory s konflikty..."
    mapfile -t conflict_files < <(find_conflicts "$directory")
    
    TOTAL_FILES=${#conflict_files[@]}
    
    if [[ $TOTAL_FILES -eq 0 ]]; then
        log_info "Žádné konflikty nenalezeny ✓"
        exit 0
    fi
    
    log_info "Nalezeno konfliktů: $TOTAL_FILES"
    log_info ""
    
    # Potvrzení
    if [[ "$strategy" != "interactive" ]]; then
        read -p "Pokračovat s čištěním? (y/n): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Zrušeno uživatelem"
            exit 0
        fi
    fi
    
    # Čištění souborů
    for file in "${conflict_files[@]}"; do
        echo ""
        log_info "Zpracovávám: $file"
        
        if clean_conflict "$file" "$strategy"; then
            ((CLEANED_FILES++))
        else
            ((ERRORS++))
            log_error "Selhalo čištění: $file"
        fi
    done
    
    # Výsledky
    echo ""
    log_info "==================================="
    log_info "Statistiky:"
    log_info "  Celkem souborů:  $TOTAL_FILES"
    log_info "  Vyčištěno:       $CLEANED_FILES"
    log_info "  Chyby:           $ERRORS"
    log_info "==================================="
    
    if [[ $CLEANED_FILES -gt 0 ]]; then
        log_info ""
        log_info "Backupy jsou uloženy jako: <soubor>.backup"
        log_info "Pro odstranění backupů: find . -name '*.backup' -delete"
    fi
    
    if [[ $ERRORS -gt 0 ]]; then
        log_warn ""
        log_warn "Některé soubory nebyly vyčištěny. Zkontroluj je manuálně."
        exit 1
    fi
    
    exit 0
}

main "$@"
