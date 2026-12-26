#!/usr/bin/env bash
set -e

unset DOTFILES_LOADED
unset BASH_STYLE_LOADED
unset DOTFILES_REPO
unset DOTFILES_REPO_DIR
unset DOTFILES_CONFIG_FILE
unset DOTFILES_CONFIG_DIR
unset OS_TYPE

_get_os_type() {
    if [ -z "$OS_TYPE" ]; then
        echo "[ INFO ] Detecting OS.." >&2
        if [[ "$OSTYPE" == "linux-gnu"* ]]; then
            if grep -qi microsoft /proc/version; then
                OS_TYPE="wsl"
            else
                OS_TYPE="linux"
            fi
        elif [[ "$OSTYPE" == "darwin"* ]]; then
            OS_TYPE="macos"
        else
            echo "[ ERR  ] Unsupported OS: $OSTYPE"
            exit 1
        fi
    fi

    echo "$OS_TYPE"
}

# Load bash_function to use set_config
. ./setup/bash/bash_functions || {
    echo "Error: Could not source bash_functions"
    exit 1
}

ENV_LOADED=false
if [ -f .env ]; then
    echo "[ INFO ] Configuration loaded from .env"
    . .env
    ENV_LOADED=true
else
    LOADED_DOTFILES_CONFIG_FILE="$HOME/.config/dotfiles/.dotfile_config"
    if [[ -f "$LOADED_DOTFILES_CONFIG_FILE" ]]; then
        echo "[ INFO ] Configuration loaded from $LOADED_DOTFILES_CONFIG_FILE"
        . "$LOADED_DOTFILES_CONFIG_FILE"
        ENV_LOADED=true
    fi
fi

# Temp patch
if [[ "$ENV_LOADED" == "false" && -z "$LOADED_DOTFILES_CONFIG_FILE" ]]; then
    OLD_DOTFILES_CONFIG_FILE="$HOME/.config/dotfiles/.dotfile_config.env"
    if [[ -f "$OLD_DOTFILES_CONFIG_FILE" ]]; then
        echo "[ INFO ] Configuration loaded from $OLD_DOTFILES_CONFIG_FILE"
        . "$OLD_DOTFILES_CONFIG_FILE"

        mv "$OLD_DOTFILES_CONFIG_FILE" "$HOME/.config/dotfiles/.dotfile_config"

        set_config "DOTFILES_CONFIG_FILE" "$HOME/.config/dotfiles/.dotfile_config"
    fi
fi

DEFAULT_DOTFILES_REPO="https://github.com/tu-nguyen/dotfiles.git"
DEFAULT_DOTFILES_REPO_DIR="$(pwd)"
DEFAULT_GITSTATUS_DIR="$HOME/.gitstatus"
DEFAULT_DOTFILES_CONFIG_DIR=$HOME/.config/dotfiles
DEFAULT_DOTFILES_CONFIG_FILE="$DEFAULT_DOTFILES_CONFIG_DIR/.dotfile_config"
DEFAULT_OS_TYPE=$(_get_os_type)
GITSTATUS_DIR="$HOME/.gitstatus"

if [[ "$ENV_LOADED" == "false" ]]; then
    echo "[ WARN ] .env and .dotfile_config files not found. Script will rely on defaults."
    : "${DOTFILES_REPO:="$DEFAULT_DOTFILES_REPO"}"
    : "${DOTFILES_REPO_DIR:="$DEFAULT_DOTFILES_REPO_DIR"}"
    : "${DOTFILES_CONFIG_DIR:="$DEFAULT_DOTFILES_CONFIG_DIR"}"
    : "${DOTFILES_CONFIG_FILE:="$DEFAULT_DOTFILES_CONFIG_FILE"}"
    : "${OS_TYPE:=$DEFAULT_OS_TYPE}"

    mkdir -p "$DOTFILES_CONFIG_DIR"
    echo "DOTFILES_REPO=$DOTFILES_REPO" >> "$DOTFILES_CONFIG_FILE"
fi

if [ -z "$DOTFILES_REPO_DIR" ] || [ "$DOTFILES_REPO_DIR" == "/path/to/dotfiles" ]; then
    echo "[ WARN ] 'DOTFILES_REPO_DIR' was not set, falling to default $DEFAULT_DOTFILES_REPO_DIR."
    : "${DOTFILES_REPO_DIR:="$DEFAULT_DOTFILES_REPO_DIR"}"

    set_config "DOTFILES_REPO_DIR" "$DEFAULT_DOTFILES_REPO_DIR"
fi

if [ -z "$DOTFILES_REPO" ] || [ "$DOTFILES_REPO" == "https://github.com/YOUR_USERNAME/YOUR_DOTFILES_REPO.git" ]; then
    echo "[ WARN ] 'DOTFILES_REPO' was not set, falling to default $DEFAULT_DOTFILES_REPO."
    : "${DOTFILES_REPO:="$DEFAULT_DOTFILES_REPO"}"

    set_config "DOTFILES_REPO" "$DEFAULT_DOTFILES_REPO"
fi

if [ -z "$DOTFILES_CONFIG_DIR" ] || [ "$DOTFILES_CONFIG_DIR" == "/path/to/.config/dotfiles" ]; then
    echo "[ WARN ] 'DOTFILES_CONFIG_DIR' was not set, falling to default $DEFAULT_DOTFILES_CONFIG_DIR."
    : "${DOTFILES_CONFIG_DIR:="$DEFAULT_DOTFILES_CONFIG_DIR"}"

    set_config "DOTFILES_CONFIG_DIR" "$DEFAULT_DOTFILES_CONFIG_DIR"
fi

if [ -z "$DOTFILES_CONFIG_FILE" ] || [ "$DOTFILES_CONFIG_FILE" == "/path/to/.dotfile_config" ]; then
    echo "[ WARN ] 'DOTFILES_CONFIG_FILE' was not set, falling to default $DEFAULT_DOTFILES_CONFIG_FILE."
    : "${DOTFILES_CONFIG_FILE:="$DEFAULT_DOTFILES_CONFIG_FILE"}"

    set_config "DOTFILES_CONFIG_FILE" "$DEFAULT_DOTFILES_CONFIG_FILE"
fi

if [ -z "$OS_TYPE" ] || [ "$OS_TYPE" == "some_os" ]; then
    echo "[ WARN ] 'OS_TYPE' was not set, falling to default $DEFAULT_OS_TYPE."
    : "${OS_TYPE:="$DEFAULT_OS_TYPE"}"

    set_config "OS_TYPE" "$DEFAULT_OS_TYPE"
fi

unset BASH_STYLE_LOADED
. "$DOTFILES_REPO_DIR/setup/bash/bash_style" || {
    echo "Error: Could not source bash_style"
    exit 1
}
. "$DOTFILES_REPO_DIR/setup/bash/init" || {
    echo "Error: Could not source init"
    exit 1
}
. "$DOTFILES_REPO_DIR/utils.sh" || {
    echo "Error: Could not source utils.sh"
    exit 1
}

_sudo_keep

# A menu function to display options
show_menu() {
    clear
    printf "${HDR_F}==========================================${NC}\n"
    printf "    ${HDR_F}Dotfiles Setup -- Choose an Option${NC}    \n"
    printf "${HDR_F}==========================================${NC}\n"
    printf "${SEL_F}[1]${NC} Reset Pre-configuration\n"
    printf "${SEL_F}[2]${NC} Reset .bashrc\n"
    printf "${SEL_F}[3]${NC} Reset .vimrc\n"
    printf "${SEL_F}[4]${NC} Reset Git Config\n"
    printf "${SEL_F}[5]${NC} Reset VS Code Config\n"
    printf "${SEL_F}[6]${NC} Reset Firefox\n"
    printf "${SEL_F}[7]${NC} Reset WSL Config ${SUB_F}(WSL only)${NC}\n"
    printf "${SEL_F}[8]${NC} Run Gaming Registry Tweaks ${SUB_F}(WSL only)${NC}\n"
    printf "${SEL_F}[9]${NC} Reset PowerShell profile ${SUB_F}(WSL only)${NC}\n"
    printf "${SEL_F}[0]${NC} Run All of the Above ${SUB_F}(Default)${NC}\n"
    printf "${BOLD}${RED}[x] Exit${NC}\n"
    printf "${BOLD}${WHITE}==========================================x${NC}\n"
}

t "Setting up configuration files.."

chmod 600 $DEFAULT_DOTFILES_CONFIG_FILE

# if [[ -z "$target" ]]; then
if [[ $# -eq 0 ]]; then
    # User input loop
    while true; do
        show_menu
        read -p "Enter your choice (press ${HDR_F}Enter${NC} for default): " choice
        case $choice in
            1) reset_pre ;;
            2) reset_bashrc ;;
            3) reset_vimrc ;;
            4) reset_git_config ;;
            5) reset_vscode_config ;;
            6) reset_firefox ;;
            7) reset_wsl_config ;;
            8) reset_registry ;;
            9) reset_ps ;;
            "" | 0)
                echo "Running ${RED}all${NC} dotfiles resets.."
                reset_pre
                reset_bashrc
                reset_vimrc
                reset_git_config
                reset_vscode_config
                reset_firefox
                reset_wsl_config
                reset_registry
                reset_ps
                break
                ;;
            x | X | q | Q)
                clear
                exit 0 ;;
            *) t WARN "${WARN}Invalid${NC} option, please try again." ;;
        esac
        read -p "Press ${HDR_F}Enter${NC} to continue.."
    done

    echo "${OK}Setup script finished.${NC}"
    # reset_post
else
    # DIRECT COMMAND MODE (e.g., 'r bash' or 'r -f vim')
    clear
    t WARN "${WARN}Forcing bashrc reset..${NC}"
    reset_bashrc
fi

t OK "${SUCCESS}All done! You may need to exit and reopen!${NC}"
