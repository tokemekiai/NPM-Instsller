
#!/usr/bin/env bash
# ================================================================
# NPM_INSTALLER v1.1.0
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
VERSION="1.1.0"
DEFAULT_REGISTRY="https://registry.npmjs.org/"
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
BOLD='\033[1m'
NC='\033[0m'

log() {
    echo "[$(date '+%F %T')] $*" >> "$LOG_FILE"
}

line() {
    echo -e "${CYAN}=========================================================${NC}"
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
# ANIMATIONS AND LOADERS
# ================================================================

typewriter() {
    local text="$1"
    local delay="${2:-0.015}"
    local i
    for (( i=0; i<${#text}; i++ )); do
        printf "%s" "${text:$i:1}"
        sleep "$delay"
    done
    printf "\n"
}

progress_bar() {
    local label="${1:-Loading}"
    local steps="${2:-20}"
    local delay="${3:-0.03}"
    local i filled empty bar

    for (( i=0; i<=steps; i++ )); do
        filled=$(( i * 25 / steps ))
        empty=$(( 25 - filled ))
        bar=$(printf "%${filled}s" | tr ' ' '#')
        bar="${bar}$(printf "%${empty}s" | tr ' ' '-')"
        printf "\r${CYAN}[%s]${NC} %-28s %3d%%" "$bar" "$label" "$(( i * 100 / steps ))"
        sleep "$delay"
    done
    printf "\n"
}

# Runs a command in the background while showing a spinner.
# Preserves the command's real exit code.
spinner_run() {
    local message="$1"
    shift

    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local pid exit_code idx=0

    "$@" >> "$LOG_FILE" 2>&1 &
    pid=$!

    while kill -0 "$pid" 2>/dev/null; do
        printf "\r${CYAN}%s${NC} %s" "${frames[$idx]}" "$message"
        idx=$(( (idx + 1) % ${#frames[@]} ))
        sleep 0.08
    done

    wait "$pid"
    exit_code=$?
    printf "\r\033[K"
    return "$exit_code"
}

boot_animation() {
    clear
    echo -e "${CYAN}"
    typewriter "Initializing ${APP} v${VERSION}..." 0.02
    echo -e "${NC}"
    progress_bar "Loading environment" 18 0.025
    progress_bar "Preparing log stream" 14 0.025
    sleep 0.2
}

# ================================================================
# KALI LINUX LOGO
# ================================================================

show_logo() {
    clear

    echo -e "${CYAN}${BOLD}"
    cat << 'EOF'
..............                                     
            ..,;:ccc,.                             
          ......''';lxO.                           
.....''''..........,:ld;                           
           .';;;:::;,,.x,                          
      ..'''.            0Xxoc:,.  ...              
  ....                ,ONkc;,;cokOdc',.            
 .                   OMo           ':ddo.          
                    dMc               :OO;         
                    0M.                 .:o.       
                    ;Wd                            
                     ;XO,                          
                       ,d0Odlc;,..                 
                           ..',;:cdOOd::,.         
                                    .:d;.':;.      
                                       'd,  .'     
                                         ;l   ..   
                                          .o       
                                            c      
                                            .'     
                                             .     
             K A L I   L I N U X
EOF
    echo -e "${NC}"

    line
    echo -e "${PURPLE}       NPM INSTALLER v${VERSION} (KALI LINUX EDITION)${NC}"
    echo -e "${WHITE}       LINUX PACKAGE MANAGEMENT & DIAGNOSTIC SUITE${NC}"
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
    echo -e "${GREEN}Session Log:${NC} $LOG_FILE"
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
    progress_bar "Checking system package manager" 12 0.02

    case "$DISTRO" in
        kali|debian|ubuntu|linuxmint|pop)
            spinner_run "Updating APT package lists..." run_sudo apt update || {
                error "Failed to update APT repositories."
                return 1
            }
            spinner_run "Installing nodejs and npm via APT..." run_sudo apt install -y nodejs npm || {
                error "APT installation of nodejs and npm failed."
                return 1
            }
            ;;

        arch|manjaro|endeavouros)
            spinner_run "Installing nodejs and npm via pacman..." run_sudo pacman -Sy --needed nodejs npm || {
                error "pacman installation failed."
                return 1
            }
            ;;

        fedora|rhel|centos|rocky|almalinux)
            spinner_run "Installing nodejs and npm via dnf..." run_sudo dnf install -y nodejs npm || {
                error "dnf installation failed."
                return 1
            }
            ;;

        opensuse*|opensuse-tumbleweed|sles)
            spinner_run "Installing nodejs and npm via zypper..." run_sudo zypper install -y nodejs npm || {
                error "zypper installation failed."
                return 1
            }
            ;;

        alpine)
            spinner_run "Installing nodejs and npm via apk..." run_sudo apk add nodejs npm || {
                error "apk installation failed."
                return 1
            }
            ;;

        *)
            error "Unsupported distribution: $DISTRO"
            echo "Install Node.js and NPM using your distribution's official documentation."
            return 1
            ;;
    esac

    progress_bar "Verifying Node.js and NPM binaries" 12 0.02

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
        error "NPM is not installed. Use option [01] to install Node.js and NPM."
        return 1
    fi
    return 0
}

# ================================================================
# PACKAGE INSTALLATION AND INSPECTION
# ================================================================

install_package() {
    check_npm || return

    echo
    read -rp "Package name: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    if spinner_run "Installing $PACKAGE..." npm install "$PACKAGE"; then
        success "Package '$PACKAGE' installed."
    else
        error "Failed to install '$PACKAGE'. Check log for details."
    fi
}

install_dev_package() {
    check_npm || return

    read -rp "Development package name: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    if spinner_run "Installing dev dependency $PACKAGE..." npm install --save-dev "$PACKAGE"; then
        success "Development package '$PACKAGE' installed."
    else
        error "Failed to install dev package '$PACKAGE'."
    fi
}

install_global() {
    check_npm || return

    warning "Global packages can execute code on your system."
    read -rp "Continue? (y/N): " CONFIRM

    [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && return

    read -rp "Global package name: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    if spinner_run "Installing global package $PACKAGE..." npm install --global "$PACKAGE"; then
        success "Global package '$PACKAGE' installed."
    else
        error "Failed to install global package '$PACKAGE'."
    fi
}

remove_package() {
    check_npm || return

    read -rp "Package to uninstall: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    if spinner_run "Removing $PACKAGE..." npm uninstall "$PACKAGE"; then
        success "Package '$PACKAGE' removed."
    else
        error "Failed to remove '$PACKAGE'."
    fi
}

inspect_package() {
    check_npm || return

    read -rp "Package name to inspect: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    echo
    spinner_run "Fetching metadata for $PACKAGE..." npm view "$PACKAGE" version description homepage license || {
        error "Could not fetch metadata for '$PACKAGE'."
        return 1
    }
    npm view "$PACKAGE" version description homepage license
}

explain_package() {
    check_npm || return

    if [[ ! -f package.json ]]; then
        error "No package.json found in current directory."
        return
    fi

    read -rp "Installed package to trace in dependency tree: " PACKAGE
    [[ -z "$PACKAGE" ]] && return

    npm explain "$PACKAGE"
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

    progress_bar "Creating project directory" 10 0.02
    npm init -y

    success "Project initialized in '$(pwd)'."
    info "Created package.json"
}

install_dependencies() {
    check_npm || return

    if [[ ! -f package.json ]]; then
        error "No package.json found in current directory."
        return
    fi

    if spinner_run "Installing dependencies from package.json..." npm install; then
        success "Dependencies installed."
    else
        error "Failed to install dependencies."
    fi
}

clean_install_ci() {
    check_npm || return

    if [[ ! -f package-lock.json ]]; then
        error "No package-lock.json found. 'npm ci' requires a lockfile."
        return
    fi

    warning "'npm ci' will delete and rebuild node_modules from package-lock.json."
    read -rp "Continue? (y/N): " CONFIRM
    [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && return

    if spinner_run "Running clean install (npm ci)..." npm ci; then
        success "Clean dependency tree installed from package-lock.json."
    else
        error "npm ci failed."
    fi
}

update_dependencies() {
    check_npm || return

    warning "Review package changes before deploying projects."
    if spinner_run "Updating dependencies..." npm update; then
        success "Dependencies updated."
    else
        error "Failed to update dependencies."
    fi
}

show_outdated() {
    check_npm || return
    spinner_run "Checking outdated packages..." npm outdated || true
    npm outdated || true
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

    spinner_run "Auditing package vulnerabilities..." npm audit || true
    npm audit || true
}

fix_audit() {
    check_npm || return

    warning "Automatic fixes can change dependency versions."
    read -rp "Continue with npm audit fix? (y/N): " CONFIRM

    [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && return

    if spinner_run "Applying safe audit fixes..." npm audit fix; then
        success "Audit fix process completed."
    else
        warning "Some vulnerabilities may require manual review or major version updates."
    fi
}

npm_doctor() {
    check_npm || return
    spinner_run "Running npm environment diagnostics..." npm doctor || true
    npm doctor || true
}

verify_cache() {
    check_npm || return
    spinner_run "Verifying NPM cache integrity..." npm cache verify
    npm cache verify
}

clean_cache() {
    check_npm || return

    warning "Cleaning the NPM cache removes cached tarballs and forces fresh downloads."
    read -rp "Proceed with npm cache clean --force? (y/N): " CONFIRM
    [[ "$CONFIRM" != "y" && "$CONFIRM" != "Y" ]] && return

    if spinner_run "Cleaning NPM cache..." npm cache clean --force; then
        success "NPM cache cleaned."
    else
        error "Failed to clean NPM cache."
    fi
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

    spinner_run "Searching NPM registry for '$QUERY'..." npm search "$QUERY" || true
    npm search "$QUERY" || true
}

# ================================================================
# NPM UTILITIES
# ================================================================

show_versions() {
    echo
    progress_bar "Checking runtime versions" 10 0.02
    echo
    echo -e "${CYAN}Node.js:${NC}"
    node --version 2>/dev/null || echo "Not installed"

    echo
    echo -e "${CYAN}NPM:${NC}"
    npm --version 2>/dev/null || echo "Not installed"

    echo
    echo -e "${CYAN}Git:${NC}"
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
        success "Registry configuration updated to $URL."
}

reset_registry() {
    check_npm || return

    info "Restoring official NPM registry: $DEFAULT_REGISTRY"
    npm config set registry "$DEFAULT_REGISTRY" &&
        success "Registry reset to $DEFAULT_REGISTRY."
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
# EXPANDED INFORMATION
# ================================================================

show_information() {
    clear

    line
    echo -e "${PURPLE}ABOUT NPM_INSTALLER v${VERSION}${NC}"
    line

    cat <<'EOF'
NPM_INSTALLER is a Linux-based Node.js and NPM
installation, package management, and diagnostic utility.

CORE CONCEPTS:

- package.json: Defines project metadata, scripts,
  dependencies, and semver version ranges (^ and ~).
- package-lock.json: Records exact resolved versions
  and integrity hashes for reproducible installs.
- node_modules/: Stores installed packages locally
  for the current project.
- Global packages: Installed system-wide for CLI
  tools; use caution because they run outside a
  single project sandbox.

WHAT IT CAN DO:

[01] Install Node.js and NPM.
[02] Install NPM packages.
[03] Install development dependencies.
[04] Install global packages.
[05] Remove packages.
[06] Initialize JavaScript projects.
[07] Install project dependencies.
[08] Clean install from lockfile (npm ci).
[09] Update dependencies.
[10] Inspect outdated packages.
[11] Inspect package metadata (npm view).
[12] Explain dependency tree (npm explain).
[13] Audit package security.
[14] Apply available audit fixes.
[15] Run NPM environment doctor.
[16] Verify NPM cache.
[17] Clean NPM cache.
[18] List local packages.
[19] List global packages.
[20] Search the NPM registry.
[21] Show runtime versions (Node, NPM, Git).
[22] Inspect NPM configuration.
[23] Inspect registry settings.
[24] Change registry URL.
[25] Reset registry to default.
[26] Run project scripts.
[27] View installation logs.
[28] About NPM_INSTALLER.
[29] Security warnings and usage policy.

SUPPORTED PROJECT TYPES:

- Node.js applications
- JavaScript and TypeScript projects
- React, Vue, and Angular applications
- Express.js and backend APIs
- Vite and Next.js projects
- CLI tools and automation scripts

IMPORTANT:

This program does not install every package
in the NPM registry automatically. Packages must
be selected based on project requirements,
maintainer trustworthiness, and compatibility.

EOF

    pause
}

# ================================================================
# EXPANDED SECURITY WARNINGS AND USAGE POLICY
# ================================================================

show_policy() {
    clear

    line
    echo -e "${YELLOW}SECURITY WARNINGS AND USAGE POLICY${NC}"
    line

    cat <<'EOF'
1. AUTHORIZATION
   Only install or modify software on systems you
   own or are explicitly authorized to administer.

2. SUPPLY-CHAIN AND PACKAGE SECURITY
   Third-party NPM packages execute code during
   install (lifecycle scripts) and runtime.
   Verify package names, maintainers, download
   activity, and source repositories to avoid
   typosquatting or compromised packages.

3. SUDO AND ROOT USAGE
   Avoid running npm or untrusted packages as root
   or with sudo unless required by your OS package
   manager. Prefer user-level Node/NPM setups or
   isolated project environments.

4. LOCKFILES AND DEPENDENCY REVIEWS
   Inspect diffs to package.json and
   package-lock.json before merging or deploying.
   Use 'npm ci' in CI/CD pipelines so builds use
   the verified lockfile rather than mutating it.

5. AUDIT LIMITATIONS
   'npm audit' checks known vulnerability advisories.
   Zero audit findings do not guarantee safety
   against zero-day flaws or malicious code.
   Avoid blindly running '--force' flags on fixes.

6. EXECUTING PACKAGES (npx AND GLOBAL TOOLS)
   Running unvetted CLI tools globally or via
   npx executes remote code on your machine.
   Confirm exact package names before running.

7. NETWORK AND REGISTRY INTEGRITY
   Downloads require a reliable network connection.
   Use HTTPS only and stick to trusted registries
   such as the official NPM registry.

8. BACKUPS AND DATA PROTECTION
   Keep backups or version control commits before
   updating dependencies, cleaning caches, or
   modifying system packages.

9. ACCOUNTABILITY
   You are responsible for every package installed,
   script executed, and configuration change made
   on your system.

10. DISCLAIMER
    This is an independent community utility.
    It is not an official product of NPM,
    Node.js, Arch Linux, or Kali Linux.

11. ACCEPTABLE USE
    No unauthorized access, malware distribution,
    exploitation of third-party systems, or
    illegal activity is supported or endorsed.

EOF

    pause
}

# ================================================================
# MAIN MENU
# ================================================================

main_menu() {
    while true; do
        show_logo

        echo -e "${WHITE}[01]${NC} Install Node.js + NPM          ${WHITE}[16]${NC} Verify NPM cache"
        echo -e "${WHITE}[02]${NC} Install package                ${WHITE}[17]${NC} Clean NPM cache"
        echo -e "${WHITE}[03]${NC} Install development package    ${WHITE}[18]${NC} List local packages"
        echo -e "${WHITE}[04]${NC} Install global package         ${WHITE}[19]${NC} List global packages"
        echo -e "${WHITE}[05]${NC} Remove package                 ${WHITE}[20]${NC} Search packages"
        echo -e "${WHITE}[06]${NC} Initialize project             ${WHITE}[21]${NC} Show versions"
        echo -e "${WHITE}[07]${NC} Install project dependencies   ${WHITE}[22]${NC} Show NPM configuration"
        echo -e "${WHITE}[08]${NC} Clean install (npm ci)         ${WHITE}[23]${NC} Show registry"
        echo -e "${WHITE}[09]${NC} Update dependencies            ${WHITE}[24]${NC} Change registry"
        echo -e "${WHITE}[10]${NC} Check outdated packages        ${WHITE}[25]${NC} Reset registry to default"
        echo -e "${WHITE}[11]${NC} Inspect package (npm view)     ${WHITE}[26]${NC} Run project script"
        echo -e "${WHITE}[12]${NC} Explain package (npm explain)  ${WHITE}[27]${NC} View logs"
        echo -e "${WHITE}[13]${NC} NPM security audit             ${WHITE}[28]${NC} About NPM_INSTALLER"
        echo -e "${WHITE}[14]${NC} NPM audit fix                  ${WHITE}[29]${NC} Security warnings and policy"
        echo -e "${WHITE}[15]${NC} NPM doctor                     ${WHITE}[00]${NC} Exit"

        line

        read -rp "NPM_INSTALLER > " CHOICE

        case "$CHOICE" in
            1|01) install_node ;;
            2|02) install_package ;;
            3|03) install_dev_package ;;
            4|04) install_global ;;
            5|05) remove_package ;;
            6|06) initialize_project ;;
            7|07) install_dependencies ;;
            8|08) clean_install_ci ;;
            9|09) update_dependencies ;;
            10) show_outdated ;;
            11) inspect_package ;;
            12) explain_package ;;
            13) audit_packages ;;
            14) fix_audit ;;
            15) npm_doctor ;;
            16) verify_cache ;;
            17) clean_cache ;;
            18) list_packages ;;
            19) list_global ;;
            20) search_package ;;
            21) show_versions ;;
            22) show_config ;;
            23) show_registry ;;
            24) change_registry ;;
            25) reset_registry ;;
            26) run_project_script ;;
            27) show_logs ;;
            28) show_information ;;
            29) show_policy ;;
            0|00)
                echo
                progress_bar "Closing session and saving logs" 10 0.02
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

boot_animation
show_logo
detect_distro
pause
main_menu
