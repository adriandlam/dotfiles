#!/bin/bash
#
# Rex app settings: look, terminal behaviour, theme.
#
# Keybinds live in .config/rex/init.lua (stowed). Everything here lives in the
# app's own preferences, which init.lua can't set, so it is applied through the
# app's documented client.setting.* actions instead of writing its plist. Each
# line sets an explicit value, so running this again changes nothing.
#
# Needs Rex.app open: the actions are performed by the connected app.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ok()    { printf '  \033[32m✓\033[0m %s\n' "$1"; }
skip()  { printf '  \033[33m!\033[0m %s\n' "$1"; }
head_() { printf '\n\033[1m%s\033[0m\n' "$1"; }

head_ "Rex settings"

rex="$(command -v rex || true)"
[ -z "$rex" ] && rex="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
if [ ! -x "$rex" ]; then
    skip "rex CLI not found — install Rex.app, open it once, then rerun"
    exit 0
fi
if ! "$rex" client ls 2>/dev/null | grep -q ' app '; then
    skip "Rex.app isn't running — open it, then rerun ./rex-settings.sh"
    exit 0
fi

set_() { "$rex" do "client.setting.$1" "value=$2" >/dev/null && ok "$1 = $2"; }

# Look: Glass, glass panes, tinted with the theme
set_ interface.appearance.scheme auto
set_ interface.appearance.style glass
set_ interface.appearance.glass true
set_ interface.appearance.tint true
set_ interface.animation.style snappy

# Toolbar and tabs
set_ interface.toolbar.layout above
set_ interface.toolbar.auto_hide_toolbar always_show
set_ interface.tab_behavior.fill true
set_ interface.tabs.color never

# Panes (Ghostty: window-padding-*, unfocused-split-opacity)
set_ interface.panes.density comfortable
set_ interface.panes.headers hidden
set_ interface.pane_padding.horizontal 16
set_ interface.pane_padding.vertical 16
set_ interface.pane_padding.color automatic
set_ interface.active_panes.fade both

# Type and cursor
set_ terminal.typography.font "JetBrains Mono"
set_ terminal.typography.size 12
set_ terminal.cursor.style bar
set_ terminal.cursor.blink normal

# Colours (Ghostty: palette-generate, minimum-contrast)
set_ themes.light.extended_palette true
set_ themes.dark.extended_palette true
set_ terminal.colors.contrast true
set_ terminal.colors.palette false

# Input and behaviour (Ghostty: copy-on-select, macos-option-as-alt, command)
set_ terminal.selection.copy_on_select true
set_ terminal.selection.corners true
set_ terminal.scrolling.smooth true
set_ terminal.keyboard.option sends_alt
set_ terminal.shell.command /opt/homebrew/bin/zsh
set_ developer.experimental.quick_terminal true

# Program activity: Claude & friends report working/blocked/done/error.
# Interrupt only for what needs me; working is a quiet tab dot.
act() { "$rex" do "client.setting.$1" "${@:2}" >/dev/null && ok "$1 ${*:2}"; }
set_ notifications.activity.tab_activity true
set_ notifications.activity.system_notifications true
set_ notifications.activity.dock_badge true
set_ notifications.activity.sounds true
set_ notifications.macos.terminal_notifications true
act notifications.activity.status_blocked tabs=true notifications=true sound=true sound_name=attention dock_badge=true
act notifications.activity.status_error   tabs=true notifications=true sound=true sound_name=error     dock_badge=true
act notifications.activity.status_done    tabs=true notifications=true sound=false dock_badge=true
act notifications.activity.status_working tabs=true notifications=false sound=false dock_badge=false

# Theme: import the Ghostty theme once (import isn't idempotent — it adds a copy
# every time), then select it by name.
has_theme() {
    defaults export com.superlogical.rex - 2>/dev/null | python3 -I -c '
import json, plistlib, sys
raw = plistlib.loads(sys.stdin.buffer.read()).get("Workspace.customThemes", b"[]")
sys.exit(0 if any(t.get("name") == sys.argv[1] for t in json.loads(raw)) else 1)' "$1"
}
if has_theme linear-dark; then
    ok "linear-dark theme already imported"
else
    "$rex" do client.theme.import "path=$DOTFILES/.config/ghostty/themes/linear-dark" >/dev/null
    ok "imported linear-dark theme"
fi
set_ themes.dark.palette linear-dark
set_ themes.light.palette silver-point-light
