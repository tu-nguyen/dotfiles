#!/usr/bin/env bash

# --- Start Load Configuration ---
if [ -z "$DOTFILES_CONFIG_DIR" ]; then
    DOTFILES_CONFIG_DIR="$HOME/.config/dotfiles"
fi

if [ -z "$DOTFILES_CONFIG_FILE" ]; then
    DOTFILES_CONFIG_FILE="$DOTFILES_CONFIG_DIR/.dotfile_config"
fi

if [ -f "$DOTFILES_CONFIG_FILE" ]; then
    source "$DOTFILES_CONFIG_FILE"
else
    echo "[ ERR  ] Configuration file not found at $DOTFILES_CONFIG_FILE" >&2
    exit 1
fi

DOTFILES_CONFIG_DIR="$HOME/.config/dotfiles"
[[ -f "$DOTFILES_CONFIG_DIR/.init" ]] && . "$DOTFILES_CONFIG_DIR/.init"
# --- End Load Configuration ---

# Same as in bash_exports, for a first install where that isn't loaded yet
system_certs="/etc/ssl/certs/ca-certificates.crt"
if [[ -z "$NODE_EXTRA_CA_CERTS" && -r "$system_certs" ]]; then
    export NODE_EXTRA_CA_CERTS="$system_certs"
fi

# Extensions that vscode-settings.json relies on, plus general tools
extensions=(
    "zhuangtongfa.Material-theme"
    "PKief.material-icon-theme"
    "usernamehw.errorlens"
    "eamodio.gitlens"
    "tamasfe.even-better-toml"
    "esbenp.prettier-vscode"
    "ms-vscode-remote.remote-wsl"
    "christian-kohler.path-intellisense"
    "ms-python.python"
    "ms-python.black-formatter"
    "charliermarsh.ruff"
    "batisteo.vscode-django"
    "irongeek.vscode-env"
    "mechatroner.rainbow-csv"
    "davidanson.vscode-markdownlint"
)

# Print the VS Code user settings directory for this OS
find_settings_dir() {
    local win_path

    case "$OS_TYPE" in
        linux) echo "$HOME/.config/Code/User" ;;
        macos) echo "$HOME/Library/Application Support/Code/User" ;;
        wsl)
            win_path=$(powershell.exe -NoProfile -NonInteractive -Command "\$Env:APPDATA" | tr -d '\r\n')
            if [[ -z "$win_path" ]]; then
                t ERROR "Could not determine the Windows APPDATA path." >&2
                return 1
            fi
            echo "$(wslpath -u "$win_path")/Code/User"
            ;;
        *)
            t ERROR "Unsupported OS_TYPE: '$OS_TYPE'" >&2
            return 1
            ;;
    esac
}

# Copy the settings into place, backing up a different file already there
sync_settings() {
    local src="$DOTFILES_REPO_DIR/setup/vscode/vscode-settings.json"
    local backup_dir="$DOTFILES_CONFIG_DIR/backups"
    local settings_dir dest backup

    if [[ ! -f "$src" ]]; then
        t ERROR "Settings file not found at: $src" >&2
        return 1
    fi

    settings_dir=$(find_settings_dir) || return 1
    dest="$settings_dir/settings.json"

    if cmp -s "$src" "$dest"; then
        t OK "VS Code settings are already up to date"
        return 0
    fi

    if ! mkdir -p "$settings_dir"; then
        t ERROR "Could not create: $settings_dir" >&2
        return 1
    fi

    if [[ -f "$dest" ]]; then
        backup="$backup_dir/vscode-settings.json.$(date +%Y%m%d-%H%M%S)"
        if ! mkdir -p "$backup_dir" || ! command cp "$dest" "$backup"; then
            t ERROR "Could not back up '$dest', leaving it unchanged." >&2
            return 1
        fi
        t "Backed up existing settings to $backup"
    fi

    if ! command cp "$src" "$dest"; then
        t ERROR "Could not copy the settings to '$dest'" >&2
        return 1
    fi
    t OK "VS Code settings synced to: ${VAL_F}$dest${NC}"
}

# Install any extensions that are missing
install_extensions() {
    local installed ext
    local tried_exts=() failed_exts=()

    if ! command -v code &> /dev/null; then
        t ERROR "'code' command not found, so no extensions were installed." >&2
        return 1
    fi

    if ! installed=$(code --list-extensions); then
        t ERROR "Could not list the installed VS Code extensions." >&2
        return 1
    fi
    installed=$(tr -d '\r' <<< "$installed")

    for ext in "${extensions[@]}"; do
        if grep -qixF -- "$ext" <<< "$installed"; then
            t OK "${HDR_F}$ext${NC} is already installed."
        else
            t "Attempting to install ${HDR_F}$ext${NC}.."
            code --install-extension "$ext" --force
            tried_exts+=("$ext")
        fi
    done

    # In WSL, code reports success even when an install fails, so look at the list again
    if [[ ${#tried_exts[@]} -ne 0 ]]; then
        if ! installed=$(code --list-extensions); then
            t ERROR "Could not check which VS Code extensions were installed." >&2
            return 1
        fi
        installed=$(tr -d '\r' <<< "$installed")

        for ext in "${tried_exts[@]}"; do
            grep -qixF -- "$ext" <<< "$installed" || failed_exts+=("$ext")
        done
    fi

    if [[ ${#failed_exts[@]} -ne 0 ]]; then
        t WARN "These extensions could not be installed. The errors above say why:"
        printf '  - %s\n' "${failed_exts[@]}"
        echo "To install them by hand, search for them in the Extensions view (Ctrl+Shift+X)."
        return 1
    fi
    t SUCCESS "All extensions synced successfully!"
}

# Main execution. Settings go first so a blocked network can't hold them up.
status=0
sync_settings || status=1
install_extensions || status=1
exit "$status"
