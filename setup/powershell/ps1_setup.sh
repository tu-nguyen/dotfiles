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

# Installs PowerShell 7, the tools the profile uses, and the profile itself, for both
# PowerShell 7 and the Windows PowerShell 5.1 that comes with Windows.
# Existing files are backed up before they are replaced.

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
    local name dest folder backup

    if [[ ! -f "$src" ]]; then
        t ERROR "File not found: $src" >&2
        return 1
    fi

    if [[ -z "$2" ]] || ! dest=$(wslpath -u "$2") || [[ -z "$dest" ]]; then
        t ERROR "Could not work out where Windows keeps $(basename "$src")." >&2
        return 1
    fi
    name=$(basename "$dest")
    folder=$(basename "$(dirname "$dest")") # both PowerShell versions use the same file name

    if cmp -s "$src" "$dest"; then
        t OK "$folder/$name is already up to date"
        return 0
    fi

    # Let Windows create the folder: WSL can be refused in Documents where Windows is not
    if [[ ! -d "$(dirname "$dest")" ]] &&
        ! run_ps "\$null = New-Item -ItemType Directory -Force -Path (Split-Path '${2//\'/\'\'}') -ErrorAction Stop"; then
        t ERROR "Could not create: $(dirname "$dest")" >&2
        return 1
    fi

    if [[ -f "$dest" ]]; then
        backup="$backup_dir/windows-$folder-$name.$(date +%Y%m%d-%H%M%S)"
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

# Install a Windows program with winget if it is missing
# Arguments:
#   $1: Name to show
#   $2: Command it provides
#   $3: winget id
install_app() {
    local name="$1" command="$2" id="$3"
    # WSL can hold an old PATH, so read the current one from the registry
    local find_app='
        $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
        if (Get-Command '"$command"' -CommandType Application -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }'

    if run_ps "$find_app"; then
        t OK "$name is already installed on Windows"
        return 0
    fi

    t "Installing ${HDR_F}$name${NC} on Windows. Approve the Windows prompt if one appears.."
    if ! run_ps "winget install --id $id --exact --source winget --accept-package-agreements --accept-source-agreements --disable-interactivity; exit \$LASTEXITCODE"; then
        t ERROR "Could not install $name. Try 'winget install --id $id' in PowerShell." >&2
        return 1
    fi
    t OK "Installed $name on Windows"
}

# Windows PowerShell 5.1 comes with a PSReadLine that can't suggest commands
update_psreadline() {
    if run_ps 'if (Get-Module -ListAvailable PSReadLine | Where-Object Version -ge "2.2.0") { exit 0 } else { exit 1 }'; then
        t OK "PSReadLine is new enough for suggestions"
        return 0
    fi

    t "Installing a newer ${HDR_F}PSReadLine${NC} for Windows PowerShell 5.1.."
    if ! run_ps '
        $ErrorActionPreference = "Stop"
        $ProgressPreference = "SilentlyContinue"
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Install-PackageProvider NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
        Install-Module PSReadLine -Repository PSGallery -Scope CurrentUser -Force -SkipPublisherCheck'; then
        t ERROR "Could not update PSReadLine. Suggestions will only work in PowerShell 7." >&2
        return 1
    fi
    t OK "Installed a newer PSReadLine"
}

# Main execution
if [[ "$OS_TYPE" != "wsl" ]]; then
    t ERROR "The PowerShell setup only runs from WSL." >&2
    exit 1
fi

status=0
profile="$DOTFILES_REPO_DIR/setup/powershell/Microsoft.PowerShell_profile.ps1"
sync_file "$profile" "$(run_ps '$PROFILE')" || status=1
sync_file "$profile" "$(run_ps 'Join-Path ([Environment]::GetFolderPath("MyDocuments")) "PowerShell\Microsoft.PowerShell_profile.ps1"')" || status=1
sync_file "$DOTFILES_REPO_DIR/setup/bash/starship/starship.tu.toml" "$(run_ps 'Join-Path $env:USERPROFILE ".config\starship.toml"')" || status=1
install_app "PowerShell 7" pwsh Microsoft.PowerShell || status=1
install_app Starship starship Starship.Starship || status=1
install_app fzf fzf junegunn.fzf || status=1
install_app zoxide zoxide ajeetdsouza.zoxide || status=1
update_psreadline || status=1

case "$(run_ps 'Get-ExecutionPolicy')" in
    Restricted | AllSigned)
        t WARN "Windows is set to block the profile. To allow it, run this in PowerShell:"
        echo "  Set-ExecutionPolicy -Scope CurrentUser RemoteSigned"
        ;;
esac

if [[ "$status" -eq 0 ]]; then
    t "Open a new PowerShell 7 window (pwsh) to see the changes."
    t "To make it the default: Windows Terminal > Settings > Startup > Default profile."
fi
exit "$status"
