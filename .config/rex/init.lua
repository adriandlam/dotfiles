-- Migrated from ~/.config/ghostty/config
-- Appearance and terminal settings live in the app (Settings), not here.

rex.bind("shift+cmd+r", "client.config.reload")

-- Focus: ctrl+cmd+hjkl (cmd+h is macOS Hide; cmd+k stays the session picker)
rex.bind("ctrl+cmd+h", "pane.focus", { direction = "left" })
rex.bind("ctrl+cmd+j", "pane.focus", { direction = "down" })
rex.bind("ctrl+cmd+k", "pane.focus", { direction = "up" })
rex.bind("ctrl+cmd+l", "pane.focus", { direction = "right" })

-- Resize: cmd+arrows, as in Ghostty (replaces prompt jump / line start-end)
rex.bind("cmd+left", "pane.resize", { direction = "left" })
rex.bind("cmd+right", "pane.resize", { direction = "right" })
rex.bind("cmd+up", "pane.resize", { direction = "up" })
rex.bind("cmd+down", "pane.resize", { direction = "down" })

rex.bind("alt+cmd+e", "pane.balance")

-- Ghostty sent ESC+CR on shift+enter (newline in Claude Code and friends)
rex.bind("shift+enter", "pane.send_key", { key = "alt+enter" })

-- Resume rules are read by each server (this file is stowed on yvr/yyz too).
-- A Claude session that Rex resumes after a restart comes back with permission
-- checks, even if it was started with --dangerously-skip-permissions.
rex.set("resume.trust.claude.flags.--dangerously-skip-permissions", "drop")
