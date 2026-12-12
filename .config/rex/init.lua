-- After editing: `rex config check`, then `rex config reload` (or prefix + R).
local PREFIX = "ctrl+b"
local TERMINAL = "com.superlogical.terminal"
local SHELL = "com.superlogical.terminal.shell"
local IS_WINDOWS = package.config:sub(1, 1) == "\\"

-- Rex for Windows uses Ctrl for the shortcuts that use Cmd on macOS. Leave the ones that Neovim needs to the terminal.
-- Pasting is still on ctrl+shift+v.
for _, key in ipairs({ "d", "f", "g", "v", "[", "]", "/" }) do
  rex.unbind("ctrl+" .. key)
end

local function prefix(key, action, args)
  rex.bind(PREFIX .. ">" .. key, action, args)
end

prefix(PREFIX, "pane.send_key", { key = PREFIX })

-- Windows (Rex calls them tabs)
prefix("c", "client.tab.new")
prefix("n", "client.tab.next")
prefix("p", "client.tab.previous")
prefix("ctrl+n", "client.tab.next")
prefix("ctrl+p", "client.tab.previous")
prefix(",", "client.tab.rename")
prefix("shift+7", "client.tab.close") -- &

-- tmux counts windows from 0 and Rex counts tabs from 1, so prefix + 0 is still the first one
for i = 0, 9 do
  prefix(tostring(i), "client.tab.goto", { index = i + 1 })
end

-- Panes
prefix("shift+5", "pane.split", { direction = "right" }) -- %
prefix("shift+'", "pane.split", { direction = "down" }) -- "
prefix("x", "pane.close")
prefix("z", "pane.zoom")
prefix("o", "pane.focus_next")
prefix("shift+e", "pane.balance")

for _, direction in ipairs({ "left", "down", "up", "right" }) do
  prefix(direction, "pane.focus", { direction = direction })
  prefix("ctrl+" .. direction, "pane.resize", { direction = direction, amount = 1 })
  prefix("alt+" .. direction, "pane.resize", { direction = direction, amount = 5 })
end

rex.action({
  name = "swap_pane",
  title = "Swap Pane",
  category = "Panes",
  args = { offset = "integer" },
  run = function(ctx, args)
    local view, view_err = rex.session.view({})
    if view_err then
      error(view_err, 0)
    end

    for _, window in ipairs(view.windows or {}) do
      for _, layer in ipairs(window.layers or {}) do
        local blocks = layer.kind == "tiled" and layer.blocks or {}
        for i, block in ipairs(blocks) do
          if block.block_id == ctx.block_id and #blocks > 1 then
            local other = blocks[(i - 1 + args.offset) % #blocks + 1]
            local _, err = rex.session.swap_blocks({ block_id = ctx.block_id, other_block_id = other.block_id })
            if err then
              error(err, 0)
            end
            return
          end
        end
      end
    end
  end,
})
prefix("shift+[", "swap_pane", { offset = -1 }) -- {
prefix("shift+]", "swap_pane", { offset = 1 }) -- }

-- Sessions

-- Same as get_session_name in .shrc/tools/common.sh: /home/me/workspace/repositories is workspace-repositories
local function session_name(path)
  local parts = {}
  for part in path:gmatch("[^/]+") do
    parts[#parts + 1] = (part:gsub("%.", "-"))
  end
  if #parts > 0 then
    return table.concat(parts, "-", math.max(1, #parts - 1))
  end
end

rex.action({
  name = "rename_session",
  title = "Rename Session from Current Directory",
  category = "Sessions",
  run = function(ctx)
    local target = { session_id = ctx.session_id, block_id = ctx.block_id }
    local result = ctx.block_id and rex.block.call(TERMINAL, "pwd", target)
    local path = result and result.pwd and result.pwd:match("^file://[^/]*(/.*)$")
    local name = path and session_name(path)
    if not name then
      rex.client.queue("session.rename")
      return
    end

    local label, reason = rex.ui.input({ title = "Rename session", value = name })
    if reason == "unsupported" then
      label = name
    end
    if not label then
      return
    end

    local _, err = rex.session.set_label({ label = label })
    if err then
      error(err, 0)
    end
  end,
})
prefix("shift+4", "rename_session") -- $

prefix("d", "client.window.close") -- The session keeps running, like detach
prefix("s", "session.switch")
prefix("shift+9", "session.previous") -- (
prefix("shift+0", "session.next") -- )
prefix("w", "pane.go_to")
prefix("f", "pane.go_to")

-- sesh pickers: `k` lists the open sessions, `K` lists the zoxide directories
prefix("k", "session.switch")

rex.action({
  name = "zoxide_session",
  title = "Open Session from Zoxide",
  category = "Sessions",
  run = function(ctx)
    local result, err = rex.exec.session({ "zoxide", "query", "-l" }, { block = ctx.block_id })
    if not result then
      error(err, 0)
    end
    if not result.ok then
      error("zoxide: " .. result.output, 0)
    end

    local items = {}
    for path in result.output:gmatch("[^\r\n]+") do
      items[#items + 1] = { id = path, title = path:match("([^/]+)/*$") or path, subtitle = path }
      if #items == 2000 then -- The most rex.ui.pick accepts
        break
      end
    end

    local path = rex.ui.pick({ title = "Open session", items = items })
    if not path then
      return
    end

    local label = session_name(path) or path
    local list, list_err = rex.call("session.list")
    if list_err then
      error(list_err, 0)
    end
    for _, session in ipairs(list.sessions or {}) do
      if session.label == label then
        rex.client.queue("session.select", { session_id = session.session_id })
        return
      end
    end

    local created, create_err = rex.call("session.create", {
      label = label,
      initial_windows = { { layout = rex.layout.block({ flavor = SHELL, options = { cwd = path } }) } },
    })
    if create_err then
      error(create_err, 0)
    end
    rex.client.queue("session.select", { session_id = created.session_id })
  end,
})
prefix("shift+k", "zoxide_session")

-- Copy mode, which already uses vi keys (v selects, y copies)
prefix("[", "pane.copy_mode.enter")
prefix("]", "pane.paste")

-- Misc
prefix("shift+;", "client.palette.toggle") -- :
prefix("r", "session.refresh")
prefix("shift+r", "client.config.reload")

-- vim-tmux-navigator: these move between panes, unless Vim or fzf is running and should get the key itself
prefix("ctrl+l", "pane.send_key", { key = "ctrl+l" })

local passthrough = {
  fzf = true,
  gvim = true,
  lvim = true,
  nvim = true,
  vi = true,
  view = true,
  vim = true,
  vimdiff = true,
  vimx = true,
}

local function wants_key(ctx)
  local target = { session_id = ctx.session_id, block_id = ctx.block_id }
  local process = rex.block.call(TERMINAL, "process", target)
  local name = process and process.foreground and process.foreground.name
  if not name then
    return false
  end

  -- Rex can't see the processes inside WSL, so go by whether a full-screen program is running
  if name == "wsl.exe" then
    local modes = rex.block.call(TERMINAL, "modes", target)
    return modes ~= nil and modes.screen == "alternate"
  end

  -- Nix names the real binary .nvim-wrapped
  name = name:match("([^/]+)$") or name
  name = name:gsub("^%.", ""):gsub("%-wrapped$", "")
  return passthrough[name] == true
end

local function navigate(key, action, args)
  rex.bind(key, function(ctx)
    if wants_key(ctx) then
      return false -- Rex then sends the key to the terminal
    end
    local _, err = rex.client.perform({ action = action, args = args })
    if err and args then -- The app refuses this while its Remote Control setting is off
      rex.session.focus_direction({ direction = args.direction, wrap = true })
    end
    return true
  end)
end

navigate("ctrl+h", "pane.focus", { direction = "left" })
navigate("ctrl+j", "pane.focus", { direction = "down" })
navigate("ctrl+k", "pane.focus", { direction = "up" })
navigate("ctrl+l", "pane.focus", { direction = "right" })

-- Rex for Windows doesn't have these actions yet, and warns about them whenever a window opens
if not IS_WINDOWS then
  -- Closest match to last-window and last-pane: goes back through the history of focused panes
  prefix("l", "client.navigate.back")
  prefix("b", "client.navigate.back")
  prefix(";", "client.navigate.back")
  navigate("ctrl+\\", "client.navigate.back")

  prefix("shift+1", "pane.move_to_new_tab") -- !
  prefix("shift+/", "client.key_hints.show") -- ?
end
