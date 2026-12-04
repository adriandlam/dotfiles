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

-- Project picker on cmd+p: lists ~/GitHub, opens a tab in the chosen repo.
-- Takes cmd+p from Go to Anything, which stays in the command palette.
rex.action{
  name = "open_project", title = "Open Project…",
  run = function(ctx)
    local root = os.getenv("HOME") .. "/GitHub"
    local r = rex.exec({ "ls", root })
    if not r or not r.ok then return end
    local items = {}
    for name in r.stdout:gmatch("[^\n]+") do
      items[#items + 1] = { id = root .. "/" .. name, title = name, icon = "folder" }
    end
    local dir = rex.ui.pick{ title = "Open project", items = items }
    if not dir then return end
    rex.session.new_window{ layout = rex.layout.block{
      flavor = "com.superlogical.terminal.shell", options = { cwd = dir } } }
  end,
}
rex.bind("cmd+p", "open_project")

-- cmd+t: new tab split down the middle, claude left and a shell right, both in
-- the directory of the focused pane's foreground program. claude is typed into
-- a shell rather than run as the pane's program, so quitting it leaves a prompt.
-- Takes cmd+t from the app's plain New Tab, which stays in the command palette.
rex.action{
  name = "agent_tab", title = "New Agent Tab",
  run = function(ctx)
    local terminal = "com.superlogical.terminal"
    local cwd
    if ctx.block_id then
      local p = rex.block.call(terminal, "process", { block_id = ctx.block_id })
      cwd = p and p.foreground and p.foreground.cwd
    end
    cwd = cwd or os.getenv("HOME")
    local shell = "com.superlogical.terminal.shell"
    local w, err = rex.session.new_window{
      layout = rex.layout.horizontal(0.5,
        rex.layout.block{ flavor = shell, options = { cwd = cwd, initial_input = "claude\r" } },
        rex.layout.block{ flavor = shell, options = { cwd = cwd } }),
    }
    if not w then error(err, 0) end
    rex.session.focus_block{ block_id = w.block_ids[1] }
    if ctx.client_id then
      rex.client.queue("session.select", { session_id = ctx.session_id, window_id = w.window_id })
    end
    return { window_id = w.window_id, cwd = cwd }
  end,
}
rex.bind("cmd+t", "agent_tab")

-- Sidecar from github.com/evgeny-golubev/rex-extensions, cloned
-- (not stowed) to ~/.config/rex/extensions. macOS only, so hosts without the
-- clone skip it, and pcall keeps a broken extension from failing this whole
-- file (which would also switch off the resume rule above).
local ext = os.getenv("HOME") .. "/.config/rex/extensions/"
for _, name in ipairs({ "rex-sidecar" }) do
  local f = io.open(ext .. name .. "/init.lua")
  if f then
    f:close()
    local ok, err = pcall(dofile, ext .. name .. "/init.lua")
    if not ok then rex.log("error", name .. ": " .. tostring(err)) end
  end
end
