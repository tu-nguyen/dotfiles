#!/usr/bin/env bash
# ===================================================================== #
# PS1 SETUP SCRIPT
# ===================================================================== #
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

# Installs the PowerShell profile and Starship config on Windows, then Starship
# itself. Existing files are backed up before they are replaced.

set -o pipefail # so run_ps reports PowerShell failures

# Run a command in Windows PowerShell, without its Windows line endings
run_ps() {
    powershell.exe -NoProfile -NonInteractive -Command "$1" < /dev/null | tr -d '\r'
}

# Copy a file into place, backing up a different file already there
# Arguments:
#   $1: Source file
#   $2: Destination, as a Windows path
sync_file() {
    local src="$1"
    local backup_dir="$DOTFILES_CONFIG_DIR/backups"
    local name dest backup

    if [[ ! -f "$src" ]]; then
        t ERROR "File not found: $src" >&2
        return 1
    fi

    if [[ -z "$2" ]] || ! dest=$(wslpath -u "$2") || [[ -z "$dest" ]]; then
        t ERROR "Could not work out where Windows keeps $(basename "$src")." >&2
        return 1
    fi
    name=$(basename "$dest")

    if cmp -s "$src" "$dest"; then
        t OK "$name is already up to date"
        return 0
    fi

    if ! mkdir -p "$(dirname "$dest")"; then
        t ERROR "Could not create: $(dirname "$dest")" >&2
        return 1
    fi

    if [[ -f "$dest" ]]; then
        backup="$backup_dir/windows-$name.$(date +%Y%m%d-%H%M%S)"
        if ! mkdir -p "$backup_dir" || ! command cp "$dest" "$backup"; then
            t ERROR "Could not back up '$dest', leaving it unchanged." >&2
            return 1
        fi
        t "Backed up existing $name to $backup"
    fi

    if ! command cp "$src" "$dest"; then
        t ERROR "Could not copy $name to '$dest'" >&2
        return 1
    fi
    t OK "$name synced to: ${VAL_F}$dest${NC}"
}

# Install Starship on Windows if it is missing
install_starship() {
    # WSL can hold an old PATH, so read the current one from the registry
    local find_starship='
        $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
        if (Get-Command starship -CommandType Application -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }'

    if run_ps "$find_starship"; then
        t OK "Starship is already installed on Windows"
        return 0
    fi

    t "Installing ${HDR_F}Starship${NC} on Windows. Approve the Windows prompt if one appears.."
    if ! run_ps 'winget install --id Starship.Starship --exact --source winget --accept-package-agreements --accept-source-agreements --disable-interactivity; exit $LASTEXITCODE'; then
        t ERROR "Could not install Starship. Try 'winget install --id Starship.Starship' in PowerShell." >&2
        return 1
    fi
    t OK "Installed Starship on Windows"
}

# Main execution
if [[ "$OS_TYPE" != "wsl" ]]; then
    t ERROR "The PowerShell setup only runs from WSL." >&2
    exit 1
fi

status=0
sync_file "$DOTFILES_REPO_DIR/setup/powershell/Microsoft.PowerShell_profile.ps1" "$(run_ps '$PROFILE')" || status=1
sync_file "$DOTFILES_REPO_DIR/setup/bash/starship/starship.tu.toml" "$(run_ps 'Join-Path $env:USERPROFILE ".config\starship.toml"')" || status=1
install_starship || status=1

case "$(run_ps 'Get-ExecutionPolicy')" in
    Restricted | AllSigned)
        t WARN "Windows is set to block the profile. To allow it, run this in PowerShell:"
        echo "  Set-ExecutionPolicy -Scope CurrentUser RemoteSigned"
        ;;
esac

if [[ "$status" -eq 0 ]]; then
    t "Open a new PowerShell window to see the changes."
fi
exit "$status"
