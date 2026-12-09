
#!/usr/bin/env bash
# ================================================================
# NPM_INSTALLER v1.0.0
# Node.js & NPM Installation and Management Suite
#
# Developer : Elijah Atienza
# Position  : CEO
# Company   : TokemekiAi
# Community : The Shadow Group
#
# Supported: Kali, Debian, Ubuntu, Arch, Manjaro,
#            Fedora, openSUSE, Alpine
#
# Purpose: Install and manage Node.js, NPM and packages.
# ================================================================

set -u

APP="NPM_INSTALLER"
VERSION="1.0.0"
BASE_DIR="${HOME}/.npm_installer"
LOG_DIR="${BASE_DIR}/logs"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/npm-installer-$(date +%Y%m%d-%H%M%S).log"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m'

log() {
    echo "[$(date '+%F %T')] $*" >> "$LOG_FILE"
}

line() {
    echo -e "${CYAN}=================================================${NC}"
}

pause() {
    echo
    read -rp "Press ENTER to continue..."
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $*"
    log "SUCCESS: $*"
}

error() {
    echo -e "${RED}[ERROR]${NC} $*"
    log "ERROR: $*"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $*"
    log "INFO: $*"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $*"
    log "WARNING: $*"
}

# ================================================================
# LOGOS
# ================================================================

show_logo() {
    clear

    echo -e "${RED}"
    cat <<'EOF'
       _   _ ____  __  __
      | \ | |  _ \|  \/  |
      |  \| | |_) | |\/| |
      | |\  |  __/| |  | |
      |_| \_|_|   |_|  |_|
EOF
    echo -e "${NC}"

    echo -e "${BLUE}"
    cat <<'EOF'
              /\
             /  \
            / /\ \
           / ____ \
          /_/    \_\
EOF
    echo -e "${NC}"

    line
    echo -e "${PURPLE}       NPM INSTALLER v${VERSION}${NC}"
    echo -e "${WHITE}       LINUX PACKAGE MANAGEMENT SUITE${NC}"
    line

    echo -e "${CYAN}Developer:${NC} Elijah Atienza"
    echo -e "${CYAN}Position:${NC}  CEO"
    echo -e "${CYAN}Company:${NC}   TokemekiAi"
    echo -e "${CYAN}Community:${NC} The Shadow Group"

    line
}

# ================================================================
# SYSTEM DETECTION
# ================================================================

detect_distro() {
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        DISTRO="${ID:-unknown}"
        PRETTY_NAME="${PRETTY_NAME:-Unknown Linux}"
    else
        DISTRO="unknown"
        PRETTY_NAME="Unknown Linux"
    fi

    echo -e "${GREEN}Operating System:${NC} $PRETTY_NAME"
    echo -e "${GREEN}Architecture:${NC} $(uname -m)"
    echo -e "${GREEN}Kernel:${NC} $(uname -r)"
}

# ================================================================
# ROOT / SUDO SUPPORT
# ================================================================

run_sudo() {
    if [[ $EUID -eq 0 ]]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        error "sudo is not installed."
        return 1
    fi
}

# ================================================================
# INSTALL NODE.JS AND NPM
# ================================================================

install_node() {
    line
    echo -e "${PURPLE}NODE.JS AND NPM INSTALLATION${NC}"
    line

    if command -v node >/dev/null 2>&1 &&
       command -v npm >/dev/null 2>&1; then
        warning "Node.js and NPM are already installed."
        node --version
        npm --version
        return
    fi

    warning "This will use your Linux distribution's package manager."

    case "$DISTRO" in
        kali|debian|ubuntu|linuxmint|pop)
            run_sudo apt update &&
            run_sudo apt install -y nodejs npm
            ;;

        arch|manjaro|endeavouros)
            run_sudo pacman -Sy --needed nodejs npm
            ;;

        fedora)
            run_sudo dnf install -y nodejs npm
            ;;

        rhel|centos|rocky|almalinux)
            run_sudo dnf install -y nodejs npm
            ;;

        opensuse*|opensuse-tumbleweed|sles)
            run_sudo zypper install -y nodejs npm
            ;;

        alpine)
            run_sudo apk add nodejs npm
            ;;

        *)
            error "Unsupported distribution: $DISTRO"
            echo "Install Node.js and NPM using your distribution's official documentation."
            return 1
            ;;
    esac

    if command -v node >/dev/null 2>&1 &&
       command -v npm >/dev/null 2>&1; then
        success "Node.js and NPM installation completed."
        node --version
        npm --version
    else
        error "Installation could not be verified."
    fi
}

# ================================================================
# REQUIREMENT CHECK
# ================================================================

check_npm() {
    if ! command -v npm >/dev/null 2>&1; then
        error "NPM is not installed."
        return 1
    fi
    return 0
}

# ================================================================
# PACKAGE INSTALLATION
# ================================================================

install_package() {
    check_npm || return

    echo
    read -rp "Package name: " PACKAGE

    [[ -z "$PACKAGE" ]] && return

    npm install "$PACKAGE" && success "Package installed."
}

install_dev_package() {
    check_npm || return

    read -rp "Development package name: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    npm install --save-dev "$PACKAGE" &&
        success "Development package installed."
}

install_global() {
    check_npm || return

    warning "Global packages can execute code on your system."
    read -rp "Continue? (y/N): " CONFIRM

    [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && return

    read -rp "Global package name: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    npm install --global "$PACKAGE" &&
        success "Global package installed."
}

remove_package() {
    check_npm || return

    read -rp "Package to uninstall: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    npm uninstall "$PACKAGE" &&
        success "Package removed."
}

# ================================================================
# PROJECT MANAGEMENT
# ================================================================

initialize_project() {
    check_npm || return

    read -rp "Project directory name: " PROJECT

    [[ -z "$PROJECT" ]] && return

    mkdir -p "$PROJECT" || return
    cd "$PROJECT" || return

    npm init -y

    success "Project initialized."
    info "Created package.json"
}

install_dependencies() {
    check_npm || return

    if [[ ! -f package.json ]]; then
        error "No package.json found in current directory."
        return
    fi

    npm install && success "Dependencies installed."
}

update_dependencies() {
    check_npm || return

    warning "Review package changes before deploying projects."
    npm update && success "Dependencies updated."
}

show_outdated() {
    check_npm || return
    npm outdated
}

# ================================================================
# SECURITY AND DIAGNOSTICS
# ================================================================

audit_packages() {
    check_npm || return

    if [[ ! -f package.json ]]; then
        error "No package.json found."
        return
    fi

    npm audit
}

fix_audit() {
    check_npm || return

    warning "Automatic fixes can change dependency versions."
    read -rp "Continue with npm audit fix? (y/N): " CONFIRM

    [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && return

    npm audit fix
}

npm_doctor() {
    check_npm || return
    npm doctor
}

verify_cache() {
    check_npm || return
    npm cache verify
}

list_packages() {
    check_npm || return
    npm list --depth=0
}

list_global() {
    check_npm || return
    npm list --global --depth=0
}

search_package() {
    check_npm || return

    read -rp "Search package: " QUERY
    [[ -z "$QUERY" ]] && return

    npm search "$QUERY"
}

# ================================================================
# NPM UTILITIES
# ================================================================

show_versions() {
    echo
    echo "Node.js:"
    node --version 2>/dev/null || echo "Not installed"

    echo
    echo "NPM:"
    npm --version 2>/dev/null || echo "Not installed"

    echo
    echo "Git:"
    git --version 2>/dev/null || echo "Not installed"
}

show_config() {
    check_npm || return
    npm config list
}

show_registry() {
    check_npm || return
    npm config get registry
}

change_registry() {
    check_npm || return

    warning "Use only a trusted NPM registry."
    read -rp "Registry URL (blank to cancel): " URL

    [[ -z "$URL" ]] && return

    if [[ "$URL" != https://* ]]; then
        error "Only HTTPS registry URLs are accepted."
        return
    fi

    npm config set registry "$URL" &&
        success "Registry configuration updated."
}

run_project_script() {
    check_npm || return

    if [[ ! -f package.json ]]; then
        error "No package.json found."
        return
    fi

    echo "Available project scripts:"
    npm run

    read -rp "Script name: " SCRIPT
    [[ -z "$SCRIPT" ]] && return

    npm run "$SCRIPT"
}

show_logs() {
    echo
    echo "Log file: $LOG_FILE"
    if [[ -f "$LOG_FILE" ]]; then
        tail -n 40 "$LOG_FILE"
    fi
}

# ================================================================
# INFORMATION
# ================================================================

show_information() {
    clear

    line
    echo -e "${PURPLE}ABOUT NPM_INSTALLER${NC}"
    line

    cat <<'EOF'
NPM_INSTALLER is a Linux-based Node.js and NPM
installation and package management utility.

WHAT IT CAN DO:

[01] Install Node.js and NPM.
[02] Install NPM packages.
[03] Install development dependencies.
[04] Install global packages.
[05] Remove packages.
[06] Initialize JavaScript projects.
[07] Install project dependencies.
[08] Update dependencies.
[09] Inspect outdated packages.
[10] Audit package security.
[11] Apply available audit fixes.
[12] Verify NPM cache.
[13] List installed packages.
[14] List global packages.
[15] Search the NPM registry.
[16] Inspect NPM configuration.
[17] Inspect registry settings.
[18] Run project scripts.
[19] Diagnose NPM environment.
[20] View installation logs.

SUPPORTED PROJECT TYPES:

- Node.js applications
- JavaScript projects
- TypeScript projects
- React applications
- Vue applications
- Angular applications
- Express.js applications
- Vite projects
- Next.js projects
- Other NPM-compatible projects

IMPORTANT:

This program does not install every package
in the NPM registry automatically.

Packages must be selected based on project
requirements and compatibility.

EOF

    pause
}

show_policy() {
    clear

    line
    echo -e "${YELLOW}SECURITY WARNINGS AND USAGE POLICY${NC}"
    line

    cat <<'EOF'
1. AUTHORIZATION
   Only install software on systems you own
   or are authorized to administer.

2. PACKAGE SECURITY
   NPM packages may contain malicious code.
   Review package sources before installing.

3. SUDO WARNING
   Avoid running NPM packages as root unless
   absolutely necessary.

4. DEPENDENCIES
   Review package.json and package-lock.json
   before accepting major dependency changes.

5. AUDIT
   npm audit reports known vulnerabilities.
   It does not guarantee that software is safe.

6. NETWORK
   Downloads require an internet connection.

7. REGISTRY
   Prefer the official NPM registry or other
   trusted HTTPS registries.

8. DATA
   Keep backups of important projects.

9. RESPONSIBILITY
   Users are responsible for packages they
   choose to install and execute.

10. DISCLAIMER
    This is an independent community utility.
    It is not an official product of NPM,
    Node.js, Arch Linux, or Kali Linux.

11. POLICY
    No unauthorized access, harmful software,
    or illegal activity is endorsed.

EOF

    pause
}

# ================================================================
# MAIN MENU
# ================================================================

main_menu() {
    while true; do
        show_logo

        echo -e "${WHITE}[01]${NC} Install Node.js + NPM"
        echo -e "${WHITE}[02]${NC} Install package"
        echo -e "${WHITE}[03]${NC} Install development package"
        echo -e "${WHITE}[04]${NC} Install global package"
        echo -e "${WHITE}[05]${NC} Remove package"
        echo -e "${WHITE}[06]${NC} Initialize project"
        echo -e "${WHITE}[07]${NC} Install project dependencies"
        echo -e "${WHITE}[08]${NC} Update dependencies"
        echo -e "${WHITE}[09]${NC} Check outdated packages"
        echo -e "${WHITE}[10]${NC} NPM security audit"
        echo -e "${WHITE}[11]${NC} NPM audit fix"
        echo -e "${WHITE}[12]${NC} NPM doctor"
        echo -e "${WHITE}[13]${NC} Verify NPM cache"
        echo -e "${WHITE}[14]${NC} List local packages"
        echo -e "${WHITE}[15]${NC} List global packages"
        echo -e "${WHITE}[16]${NC} Search packages"
        echo -e "${WHITE}[17]${NC} Show versions"
        echo -e "${WHITE}[18]${NC} Show NPM configuration"
        echo -e "${WHITE}[19]${NC} Show registry"
        echo -e "${WHITE}[20]${NC} Change registry"
        echo -e "${WHITE}[21]${NC} Run project script"
        echo -e "${WHITE}[22]${NC} View logs"
        echo -e "${WHITE}[23]${NC} About NPM_INSTALLER"
        echo -e "${WHITE}[24]${NC} Security warnings and policy"
        echo -e "${WHITE}[00]${NC} Exit"

        line

        read -rp "NPM_INSTALLER > " CHOICE

        case "$CHOICE" in
            1) install_node ;;
            2) install_package ;;
            3) install_dev_package ;;
            4) install_global ;;
            5) remove_package ;;
            6) initialize_project ;;
            7) install_dependencies ;;
            8) update_dependencies ;;
            9) show_outdated ;;
            10) audit_packages ;;
            11) fix_audit ;;
            12) npm_doctor ;;
            13) verify_cache ;;
            14) list_packages ;;
            15) list_global ;;
            16) search_package ;;
            17) show_versions ;;
            18) show_config ;;
            19) show_registry ;;
            20) change_registry ;;
            21) run_project_script ;;
            22) show_logs ;;
            23) show_information ;;
            24) show_policy ;;
            0|00)
                echo -e "${GREEN}Thank you for using NPM_INSTALLER.${NC}"
                exit 0
                ;;
            *)
                error "Invalid menu option."
                ;;
        esac

        pause
    done
}

# ================================================================
# START
# ================================================================

log "Starting $APP v$VERSION"

detect_distro
main_menu
