-- Migrated from ~/.config/ghostty/config
-- Appearance and terminal settings live in the app (Settings), not here.

rex.bind("shift+cmd+r", "client.config.reload")

-- Focus: ctrl+cmd+hjkl (cmd+h is macOS Hide; cmd+k is the tab picker below)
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

local shell = "com.superlogical.terminal.shell"

-- Opens a tab split down the middle, claude on the left and a shell on the
-- right, both in `cwd`. claude is typed into a shell rather than run as the
-- pane's program, so quitting it leaves a prompt. Focuses claude and brings the
-- tab to the front.
-- The app doesn't follow the server's active tab, so it's asked to show the tab.
-- Not with rex.client.queue: after the cmd+p picker that request reaches the
-- app before the new tab does, and the app logs "has no window" and stays put.
-- A separate `rex do`, a moment later, arrives after it.
local REX_APP = os.getenv("HOME")
  .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
local function show(ctx, session_id, window_id)
  if not ctx.client_id then return end
  rex.exec.start({ "sh", "-c",
    'sleep 0.3; r=$(command -v rex) || r="$0"; exec "$r" -C "$1" do session.select session_id="$2" window_id="$3"',
    REX_APP, ctx.client_id, session_id, window_id }, { detach = true, stdout = false, stderr = false })
end
local function open_tab(ctx, cwd)
  local w, err = rex.session.new_window{ layout = rex.layout.horizontal(0.5,
    rex.layout.block{ flavor = shell, options = { cwd = cwd, initial_input = "claude\r" } },
    rex.layout.block{ flavor = shell, options = { cwd = cwd } }) }
  if not w then error(err, 0) end
  rex.session.focus_block{ block_id = w.block_ids[1] }
  show(ctx, ctx.session_id, w.window_id)
  return w
end

-- Project picker on cmd+p: lists ~/GitHub, opens an agent tab (as cmd+t) in the chosen repo.
-- Takes cmd+p from Go to Anything, which stays in the command palette.
-- `rex do open_project dir=PATH` skips the picker.
rex.action{
  name = "open_project", title = "Open Project…",
  args = { dir = "string?" },
  run = function(ctx, args)
    local dir = args.dir
    if not dir then
      local root = os.getenv("HOME") .. "/GitHub"
      local r = rex.exec({ "ls", root })
      if not r or not r.ok then return end
      local items = {}
      for name in r.stdout:gmatch("[^\n]+") do
        items[#items + 1] = { id = root .. "/" .. name, title = name, icon = "folder" }
      end
      dir = rex.ui.pick{ title = "Open project", items = items }
      if not dir then return end
    end
    local w = open_tab(ctx, dir)
    return { window_id = w.window_id, cwd = dir }
  end,
}
rex.bind("cmd+p", "open_project")

-- cmd+t: agent tab in the directory of the focused pane's foreground program.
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
    local w = open_tab(ctx, cwd)
    return { window_id = w.window_id, cwd = cwd }
  end,
}
rex.bind("cmd+t", "agent_tab")

-- Folder in tab names, machine in session names: tabs from
-- github.com/luongnv89/rex-extensions, cloned (not stowed) to
-- ~/.config/rex/rex-extensions and pinned to a3969b3; review before pulling.
-- Hosts without the clone skip it. cmd+shift+l turns it off (names go back).
local tabs = os.getenv("HOME") .. "/.config/rex/rex-extensions/tabs/rex-tabs.lua"
local f = io.open(tabs)
if f then
  f:close()
  local ok, err = pcall(dofile, tabs)
  if ok then rex.bind("cmd+shift+l", "tab_locations")
  else rex.log("error", "rex-tabs: " .. tostring(err)) end
end

-- cmd+k: every tab in every session on this server, as "tab · session".
-- Takes cmd+k from Change Session…, which stays in the command palette.
-- Other hosts' (yvr/yyz) tabs aren't listed: rex.call only reaches this server.
rex.action{
  name = "pick_tab", title = "Go to Tab…",
  run = function(ctx)
    local items = {}
    for _, s in ipairs(rex.call("session.list", {}).sessions) do
      -- session.attach returns the view. Never session.detach here: it detached
      -- the app from every session, and each tab then failed with "stream is
      -- not attached to session" (409) once the app reconnected.
      local a = rex.call("session.attach", { session_id = s.session_id })
      for i, w in ipairs(a and a.view.windows or {}) do
        local name = (w.label ~= nil and w.label ~= "") and w.label or ("Tab " .. i)
        items[#items + 1] = { id = s.session_id .. "|" .. w.window_id,
          title = name .. "  ·  " .. s.label, icon = "terminal" }
      end
    end
    local pick = rex.ui.pick{ title = "Go to tab", items = items }
    if not pick then return end
    local sid, wid = pick:match("^(.-)|(.*)$")
    show(ctx, sid, wid)
  end,
}
rex.bind("cmd+k", "pick_tab")
