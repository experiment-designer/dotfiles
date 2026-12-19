#!/bin/bash

# Shared by the collector and installer. Keep every managed path here so the
# two directions cannot drift apart.

HOME_DOTFILES=(
    ".agents/skills/agy-task"
    ".claude/keybindings.json"
    ".claude/skills/agy-live"
    ".claude/skills/agy-task"
    ".codex/skills/agy-task"
    ".config/autostart/remmina-applet.desktop"
    ".config/chromium-flags.conf"
    ".config/gamma-launcher/config.ini"
    ".config/git/ignore"
    ".config/input-remapper-2/config.json"
    ".config/input-remapper-2/presets/Logitech G305 X SL/stalker.json"
    ".config/input-remapper-2/presets/Logitech USB Receiver/stalker.json"
    ".config/mimeapps.list"
    ".config/systemd/user/red-repo@.service"
    ".config/systemd/user/red-repo-router.service"
    ".config/systemd/user/stalker-autosave.service"
    ".local/share/applications/firefox-developer-edition.desktop"
    ".mozilla/native-messaging-hosts/tridactyl.json"
    ".bashrc"
    ".xbindkeysrc"
    ".xinitrc"
    ".zshrc"
    ".zprofile"
    ".Xresources"
    ".tmux.conf"
    ".gitconfig"
)

CONFIG_DIRS=(
    "alacritty"
    "awesome"
    "btop"
    "chromium-phosphor-theme"
    "fontconfig"
    "gtk-3.0"
    "nvim"
    "tridactyl"
    "wezterm"
)

# These files are installed into Firefox Developer Edition's generated profile
# directory instead of ~/.config directly.
FIREFOX_PROFILE_FILES=(
    "user.js"
    "chrome/userChrome.css"
    "chrome/userContent.css"
    "chrome/chrome-parts"
    "chrome/content-parts"
)

USER_SCRIPTS=(
    "bin/firefox"
    "bin/firefox-developer-edition"
    "BMT.sh"
    "bin/blip"
    "bin/blip-post-bash"
    "bin/rice-shot"
    "bin/startpage-server"
    "bin/term"
    "bin/open-link"
    "bin/brightness-step"
    "bin/btop"
    "bin/build-newtab-xpi"
    "bin/claude-usage"
    "bin/gemini-task"
    "bin/red-repo-router"
    "bin/red-sync"
    "bin/htop"
    "bin/steam"
)

XORG_CONFIGS=(
    "30-touchpad.conf"
    "30-g305.conf"
)

UDEV_RULES=(
    "90-battery-threshold.rules"
)

PAM_CONFIGS=(
    "system-local-login"
    "xsecurelock"
)

SYSTEM_SLEEP_SCRIPTS=(
    "xsecurelock"
)

SYSTEMD_LOGIND_CONFIGS=(
    "60-power-button.conf"
    "61-lid-lock.conf"
)

UPOWER_CONFIGS=(
    "UPower.conf"
)

TLP_CONFIGS=("60-dotfiles-charge.conf")

# The T14s already sets this policy in /etc/sudoers. Manage the drop-in on nano.
SUDOERS_CONFIGS=()
if [[ "$(uname -n)" == nano ]]; then
    SUDOERS_CONFIGS=("90-dotfiles-guy")
fi

find_firefox_developer_profile() {
    local firefox_root="${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox"
    local result
    [ -f "$firefox_root/profiles.ini" ] || return 1

    result="$(awk -v root="$firefox_root" '
        /^\[/ { if (found) exit; name = ""; path = ""; rel = "1" }
        /^Name=/ { name = substr($0, 6) }
        /^Path=/ { path = substr($0, 6) }
        /^IsRelative=/ { rel = substr($0, 12) }
        name == "dev-edition-default" && path != "" { found = 1 }
        END { if (found) print (rel == "0") ? path : root "/" path }
    ' "$firefox_root/profiles.ini")"

    [ -n "$result" ] && printf '%s\n' "$result"
}
