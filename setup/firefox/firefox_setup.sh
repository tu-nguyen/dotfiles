#!/usr/bin/env bash
# ===================================================================== #
# FIREFOX SCRIPT
# ===================================================================== #
# This script automates the setup of userChrome.css for Firefox.
# It finds the profile Firefox uses, copies userChrome.css into its 'chrome'
# directory, and enables it through user.js. Replaced files are backed up.
# treestyletab.css has to be loaded by hand in the add-on's options.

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

# Function to check if a specific Firefox add-on is installed and enabled
# Arguments:
#   $1: Full path to the Firefox profile directory
#   $2: The ID of the add-on to check (e.g., "treestyletab@piro.mo")
# Returns 0 if enabled, 1 if missing or disabled, 2 if it could not be checked
check_addon_installed() {
    local profile_dir="$1"
    local addon_id="$2"
    local extensions_json="$profile_dir/extensions.json"

    t DEBUG "Checking for add-on '$addon_id' in '$extensions_json'"  >&2

    if [ ! -f "$extensions_json" ]; then
        t WARNING "extensions.json not found at '$extensions_json'. Cannot check add-on status." >&2
        return 2
    fi

    # Check if jq is installed
    if ! command -v jq &> /dev/null; then
        t Error "'jq' command not found. Please install jq to check add-on status (e.g., sudo apt install jq)." >&2
        return 2
    fi

    # Use jq to check for the add-on.
    # .addons[] iterates through each add-on object.
    # select(.id == "$addon_id") filters for the specific add-on.
    # .userDisabled == false checks if it's NOT user-disabled (i.e., enabled).
    # .active == true checks if it's currently active (loaded in memory).
    # .appDisabled == false checks if it's NOT disabled by the application (e.g., compatibility issues).
    # The output is then piped to head -n 1 to get just one match if found.

    local is_installed=$(jq -r --arg ADDON_ID "$addon_id" \
        '.addons[] | select(.id == $ADDON_ID and .userDisabled == false and .active == true and .appDisabled == false) | .id' \
        "$extensions_json" | head -n 1)

    if [ -n "$is_installed" ]; then
        t OK "Add-on ${HDR_F}$addon_id (Tree Style Tab)${NC} is installed and enabled."
        return 0 # Add-on is installed and enabled
    else
        t ERR "Add-on ${ERR}$addon_id (Tree Style Tab)${NC} is NOT found or not enabled."
        # You might want to provide instructions to the user here.
        return 1 # Add-on not found or not enabled
    fi
}

# Function to find the Firefox profile directory
find_firefox_path() {
    local profile_base_path=""

    if  [[ "$OS_TYPE" == "linux" ]]; then
        if [ -d "$HOME/.mozilla/firefox" ]; then
            profile_base_path="$HOME/.mozilla/firefox"
        else
            profile_base_path="$HOME/snap/firefox/common/.mozilla/firefox" # Snap path
        fi
    elif [[ "$OS_TYPE" == "wsl" ]]; then
        local raw_win_appdata=$(powershell.exe -NoProfile -NonInteractive -Command "\$Env:APPDATA" | tr -d '\r\n')
        local raw_win_userprofile=$(powershell.exe -NoProfile -NonInteractive -Command "\$Env:USERPROFILE" | tr -d '\r\n')

        if [ -n "$raw_win_appdata" ]; then
            profile_base_path=$(wslpath -u "$raw_win_appdata")/Mozilla/Firefox
        elif [ -n "$raw_win_userprofile" ]; then
            profile_base_path=$(wslpath -u "$raw_win_userprofile")/AppData/Roaming/Mozilla/Firefox
        else
            t ERROR "Could not determine Windows APPDATA or USERPROFILE paths." >&2
            exit 1
        fi
    elif [[ "$OS_TYPE" == "macos" ]]; then
        profile_base_path="$HOME/Library/Application Support/Firefox"
    fi

    echo "$profile_base_path"
}

# Resolve a path from profiles.ini, which may be relative or absolute
resolve_profile_path() {
    local path="$1"

    case "$path" in
        /*)             echo "$path" ;;
        [A-Za-z]:[\\/]*) wslpath -u "$path" ;;
        *)              echo "$FF_PATH/$path" ;;
    esac
}

# Print the most recently used profile from a list of directories on stdin.
# prefs.js only exists in profiles Firefox has actually run with.
newest_profile() {
    local dir newest=""

    while IFS= read -r dir; do
        [[ -f "$dir/prefs.js" ]] || continue
        if [[ -z "$newest" || "$dir/prefs.js" -nt "$newest/prefs.js" ]]; then
            newest="$dir"
        fi
    done

    [[ -n "$newest" ]] && echo "$newest"
}

# Function to find the profile Firefox uses, inside FF_PATH
find_firefox_profile() {
    local profiles_ini="$FF_PATH/profiles.ini"
    local path

    if [[ -f "$profiles_ini" ]]; then
        # [Install...] names the profile each Firefox install really opens
        tr -d '\r' < "$profiles_ini" |
            awk '/^\[/ { install = /^\[Install/ } install && sub(/^Default=/, "")' |
            while IFS= read -r path; do resolve_profile_path "$path"; done |
            newest_profile && return 0

        # Older layout: the [Profile...] section marked Default=1
        tr -d '\r' < "$profiles_ini" |
            awk 'function emit() { if (path != "" && def) print path }
                 /^\[/ { emit(); path = ""; def = 0; profile = /^\[Profile/ }
                 profile && /^Path=/ { path = substr($0, 6) }
                 profile && /^Default=1$/ { def = 1 }
                 END { emit() }' |
            while IFS= read -r path; do resolve_profile_path "$path"; done |
            newest_profile && return 0
    fi

    # Fallback: the most recently used profile on disk
    printf '%s\n' "$FF_PATH"/* "$FF_PATH"/Profiles/* | newest_profile && return 0

    t ERROR "No Firefox profile found in '$FF_PATH'. Open Firefox once, then try again." >&2
    return 1
}

# Copy a file into the dotfiles backups directory
backup_file() {
    local file="$1"
    local backup_dir="$DOTFILES_CONFIG_DIR/backups"
    local backup
    backup="$backup_dir/$(basename "$file").$(date +%Y%m%d-%H%M%S)"

    if ! mkdir -p "$backup_dir" || ! command cp "$file" "$backup"; then
        t ERROR "Could not back up '$file', leaving it unchanged." >&2
        return 1
    fi
    t "Backed up existing $(basename "$file") to $backup"
}

# Function to set up userChrome.css by copying from a source
setup_userchrome_css() {
    local source_css_path="$DOTFILES_REPO_DIR/setup/firefox/userChrome.css"
    local chrome_dir="$FF_PROFILE/chrome"
    local dest_css_path="$chrome_dir/userChrome.css"

    if [[ ! -f "$source_css_path" ]]; then
        t ERROR "Source userChrome.css file not found at: $source_css_path" >&2
        return 1
    fi

    if cmp -s "$source_css_path" "$dest_css_path"; then
        t OK "userChrome.css is already up to date"
        return 0
    fi

    if ! mkdir -p "$chrome_dir"; then
        t ERROR "Could not create 'chrome' directory at: $chrome_dir" >&2
        return 1
    fi

    if [[ -f "$dest_css_path" ]]; then
        backup_file "$dest_css_path" || return 1
    fi

    if ! command cp "$source_css_path" "$dest_css_path"; then
        t ERROR "Error copying userChrome.css to '$dest_css_path'" >&2
        return 1
    fi
    t OK "Copied userChrome.css to '$dest_css_path'"
}

# Function to make Firefox load userChrome.css, through the profile's user.js
enable_userchrome_css() {
    local user_js="$FF_PROFILE/user.js"
    local pref='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'

    if [[ -f "$user_js" ]]; then
        # The last line for a pref wins, so only an existing last match counts
        if [[ "$(tr -d '\r' < "$user_js" | grep -F 'toolkit.legacyUserProfileCustomizations.stylesheets' | tail -n 1)" == "$pref" ]]; then
            t OK "user.js already enables userChrome.css"
            return 0
        fi
        backup_file "$user_js" || return 1
    fi

    # The leading newline protects a last line that has no line ending
    if ! printf '\n%s\n' "$pref" >> "$user_js"; then
        t ERROR "Could not write to '$user_js'" >&2
        return 1
    fi
    t OK "Enabled userChrome.css in user.js"
}

# Main execution
t "Attempting to set up userChrome.css for Firefox.."

FF_PATH=$(find_firefox_path) || exit 1
FF_PROFILE=$(find_firefox_profile) || exit 1
t "Found Firefox profile: $FF_PROFILE"

# The theme hides the normal tab bar, so don't install it without Tree Style Tab
check_addon_installed "$FF_PROFILE" "treestyletab@piro.sakura.ne.jp"
case $? in
    0) ;;
    1) t ERROR "Setup stopped. Install or enable Tree Style Tab, then try again." >&2; exit 1 ;;
    *) t ERROR "Setup stopped. Could not check for Tree Style Tab." >&2; exit 1 ;;
esac

setup_userchrome_css || exit 1
enable_userchrome_css || exit 1

t "${BOLD}Finish these steps in Firefox:${NC}"
echo -e "${SEL_F}1${NC}. Restart Firefox completely."
echo -e "${SEL_F}2${NC}. Open the Tree Style Tab options and go to ${HDR_F}Advanced${NC} > ${HDR_F}User Style Sheet${NC}."
echo -e "${SEL_F}3${NC}. Choose ${HDR_F}Load from File${NC} and pick ${SUB_F}treestyletab.css${NC} from:"
if [[ "$OS_TYPE" == "wsl" ]]; then
    echo "   $(wslpath -w "$DOTFILES_REPO_DIR/setup/firefox")"
else
    echo "   $DOTFILES_REPO_DIR/setup/firefox"
fi
echo -e "${SEL_F}4${NC}. Optional: right-click the toolbar and untick ${HDR_F}Menu Bar${NC} to save a row."
