local model = require("./workspace-model.luau")
local state = { open = false, generation = 0, selection = nil, window = nil, quickIndex = 1,
  quickQuery = "",
  quickSearchGeneration = 0,
  restoreTarget = nil, restoreTargetCaptured = false }

local function tr(key)
  return noctalia.tr("overview." .. key)
end

local function label(text, size, props)
  props = props or {}
  props.text, props.fontSize = text, size
  return ui.label(props)
end

local function workspaceName(workspace)
  local name = workspace.name or workspace.key
  if name == workspace.key then return tr("workspace") .. " " .. name end
  return name:gsub("^special:", "")
end

local function title(window)
  return type(window.title) == "string" and window.title ~= "" and window.title or tr("untitled_window")
end

local function iconFor(window, size)
  for _, name in ipairs(model.iconCandidates(window)) do
    local path = noctalia.appIconPath(name, size)
    if type(path) == "string" and path:sub(1, 1) == "/" then
      local extension = path:lower():match("%.([%w]+)$")
      if extension == "png" or extension == "svg" or extension == "webp" or extension == "jpg" then
        return ui.image({ path = path, width = size, height = size, fit = "contain" })
      end
    end
  end
  return ui.row({ width = size, height = size, justify = "center", align = "center",
    fill = "surface_container_high", radius = math.floor(size / 5) }, {
    ui.glyph({ name = "app-window", size = math.floor(size * .65), color = "on_surface" }),
  })
end

local function minimizedOrigins()
  local stateHome = noctalia.getenv("NOCTALIA_STATE_HOME")
  if type(stateHome) ~= "string" or stateHome:sub(1, 1) ~= "/"
      or #stateHome > 2048 or stateHome:find("[%c]") then return {} end
  -- NOCTALIA_STATE_HOME is the shared state root. pluginDataDir() stores
  -- plugin files below its Noctalia namespace.
  local text = noctalia.readFile(stateHome .. "/noctalia/plugins/data/after-hours/window-tools/origins.json")
  local value = type(text) == "string" and noctalia.json.decode(text) or nil
  return type(value) == "table" and value or {}
end

local function current()
  if not state.view then return nil end
  local workspaces = model.activeWorkspaces(state.view)
  for _, workspace in ipairs(workspaces) do
    if workspace.key == state.selection then return workspace end
  end
  local index = 1
  for i, workspace in ipairs(workspaces) do
    if workspace.key == state.view.current then index = i; break end
  end
  local workspace = workspaces[index]
  state.selection = workspace and workspace.key
  return workspace
end

local function choose(workspace)
  state.selection, state.window, state.moving = workspace.key, nil, false
  state.error = nil
  render()
end

local function chooseWindow(window, workspace)
  if workspace then state.selection = workspace.key end
  state.window, state.moving = model.token(window), false
  state.error = nil
  render()
end

local function selectedWindow(workspace)
  for _, window in ipairs(workspace.windows) do
    if model.token(window) == state.window then return window end
  end
  state.window, state.moving = nil, false
  return nil
end

local function act(verb, window, workspace)
  local code = model.action(verb, window, workspace)
  local command
  if verb == "minimize" then
    if not model.token(window) or (workspace and workspace.special) or window.fullscreen ~= 0 then return end
    command = { "noctalia", "msg", "plugin", "after-hours/window-tools:minimize", "all", "minimize", window.address }
  elseif not code then
    return
  end
  if not state.open or state.actionPending then return end
  local generation = state.generation
  state.actionPending = true
  local argv = command or { "hyprctl", "eval", code }
  if not noctalia.runAsync(argv, function(result)
    if generation ~= state.generation or not state.open then return end
    state.actionPending = false
    if result.exitCode == 0 then
      if verb == "focus" or verb == "workspace" or verb == "new_workspace" then
        -- The requested destination is now authoritative; onClose should not
        -- replace it with the previously focused client.
        state.restoreFocus = false
        panel.close()
        return
      end
      if verb ~= "maximize" and verb ~= "restore" then state.window = nil end
      state.moving = false
      state.error = nil
    else
      state.error = tr("desktop_changed")
    end
    refreshOverview()
  end) then
    state.actionPending = false
    state.error = tr("hyprland_unreachable")
    render()
  end
end

local function restoreMinimized(window)
  if not state.open or state.actionPending or not model.token(window)
      or type(window.pid) ~= "number" or window.pid < 1 then return end
  local generation = state.generation
  state.actionPending = true
  local identity = "identity " .. window.address .. " " .. tostring(window.pid)
  if not noctalia.runAsync({ "noctalia", "msg", "plugin", "after-hours/window-tools:minimize",
      "all", "restore", identity }, function(result)
        if generation ~= state.generation or not state.open then return end
        state.actionPending = false
        if result.exitCode == 0 then
          state.window = nil
          state.error = nil
        else
          state.error = tr("desktop_changed")
        end
        refreshOverview()
      end) then
    state.actionPending = false
    state.error = tr("hyprland_unreachable")
    render()
  end
end

local function readSnapshot(stdout)
  local chunks = string.split(stdout, "\n\n\n")
  if #chunks ~= 4 then return nil end
  local monitors = noctalia.json.decode(chunks[1])
  local workspaces = noctalia.json.decode(chunks[2])
  local clients = noctalia.json.decode(chunks[3])
  local active = noctalia.json.decode(chunks[4])
  if not (monitors and workspaces and clients and active) then return nil end
  return model.snapshot(monitors, workspaces, clients, active, minimizedOrigins())
end

function refreshOverview()
  if not state.open then return end
  if state.pending then state.refreshAgain = true; return end
  local generation = state.generation
  state.pending = true
  -- One IPC batch keeps the output, workspace, window and focus snapshots
  -- together. No query process or event subscription survives panel close.
  if not noctalia.runAsync({ "hyprctl", "-j", "--batch", "monitors ; workspaces ; clients ; activewindow" },
    function(result)
      if not state.open or generation ~= state.generation then return end
      state.pending = false
      local snapshot = result.exitCode == 0 and result.stdout or nil
      if snapshot == nil or snapshot ~= state.snapshot or not state.view then
        state.snapshot = snapshot
        state.view = snapshot and readSnapshot(snapshot) or nil
        if not state.restoreTargetCaptured and state.view then
          state.restoreTargetCaptured = true
          if state.view.focused and state.view.host then
            for _, workspace in ipairs(state.view.workspaces) do
              for _, window in ipairs(workspace.windows) do
                if window.address == state.view.focused and window.monitor == state.view.host.id then
                  state.restoreTarget = { address = window.address, pid = window.pid,
                    class = window.initialClass, monitor = window.monitor }
                  break
                end
              end
              if state.restoreTarget then break end
            end
          end
        end
        if state.view and state.view.host then
          if not state.viewportMonitor then
            state.viewportMonitor = state.view.host.name
          elseif not state.view.monitors[state.viewportMonitor] then
            state.restoreFocus = false
            state.viewportMonitor = state.view.host.name
          elseif state.view.host.name ~= state.viewportMonitor then
            state.restoreFocus = false
          end
        end
        state.fetchError = not state.view and tr("workspace_info_unavailable") or nil
        render()
      end
      if state.refreshAgain then state.refreshAgain = false; refreshOverview() end
    end) then
    state.pending = false
    state.fetchError = tr("hyprland_unreachable")
    render()
  end
end

local function compactTrayItem(window, subtitle, action, key)
  return ui.button({ key = key .. model.token(window), variant = "ghost", controlSize = "sm",
    enabled = not state.actionPending, tooltip = title(window) .. " · " .. subtitle,
    onClick = function() action(window) end }, {
    ui.row({ gap = 5, width = 130, height = 31, paddingH = 5, align = "center",
      fill = "surface_container_high", radius = 5, clip = true }, {
      iconFor(window, 17),
      ui.label({ text = title(window), fontSize = 10, maxWidth = 100, maxLines = 1 }),
    }),
  })
end

local function trayRows(items, columns)
  local rows = {}
  for index = 1, #items, columns do
    local cells = {}
    for offset = 0, columns - 1 do
      if items[index + offset] then table.insert(cells, items[index + offset]) end
    end
    table.insert(rows, ui.row({ gap = 5, align = "center" }, cells))
  end
  return rows
end

local function minimizedSection()
  local windows = state.view and state.view.minimized or {}
  if #windows == 0 then return nil end
  local rows = {}
  for _, window in ipairs(windows) do
    local origin = type(window.originWorkspace) == "string" and window.originWorkspace ~= ""
      and window.originWorkspace or tr("origin_unknown")
    if type(window.originMonitor) == "string" and window.originMonitor ~= "" then
      origin ..= " · " .. window.originMonitor
    end
    table.insert(rows, compactTrayItem(window, origin, restoreMinimized, "minimized:"))
  end
  return ui.column({ gap = 3, paddingH = 7, paddingV = 5, fill = "surface_container_low",
    radius = 6 }, {
    ui.label({ text = tr("minimized") .. " · " .. tostring(#windows), fontSize = 11,
      fontWeight = "bold" }),
    ui.column({ gap = 3, align = "stretch" }, trayRows(rows, 6)),
  })
end

local function specialSection()
  local rows = {}
  for _, workspace in ipairs(state.view and state.view.workspaces or {}) do
    if workspace.special then
      for _, window in ipairs(workspace.windows) do
        local target = window
        table.insert(rows, compactTrayItem(target, workspaceName(workspace), function(item)
          act("focus", item)
        end, "special:"))
      end
    end
  end
  if #rows == 0 then return nil end
  return ui.column({ gap = 3, paddingH = 7, paddingV = 5, fill = "surface_container_low",
    radius = 6 }, {
    ui.label({ text = tr("special_workspaces") .. " · " .. tostring(#rows), fontSize = 11,
      fontWeight = "bold" }),
    ui.column({ gap = 3, align = "stretch" }, trayRows(rows, 6)),
  })
end

local layoutLabels = { quick_switcher = "layout_quick_switcher", desktop_strip = "layout_desktop_strip" }

local function overviewLayout()
  local value = noctalia.getConfig("overview_layout") or "quick_switcher"
  if value == "lanes" or value == "focus_strip" or value == "storyboard" then
    return "desktop_strip"
  end
  return layoutLabels[value] and value or "quick_switcher"
end

local function outputGroups()
  local groups, byName = {}, {}
  local monitors = {}
  for _, monitor in pairs(state.view and state.view.monitors or {}) do
    table.insert(monitors, monitor)
  end
  table.sort(monitors, function(a, b)
    if (a.x or 0) ~= (b.x or 0) then return (a.x or 0) < (b.x or 0) end
    if (a.y or 0) ~= (b.y or 0) then return (a.y or 0) < (b.y or 0) end
    return tostring(a.name) < tostring(b.name)
  end)
  for _, monitor in ipairs(monitors) do
    local group = { monitor = monitor, workspaces = {} }
    table.insert(groups, group)
    byName[monitor.name] = group
  end
  for _, workspace in ipairs(model.activeWorkspaces(state.view)) do
    local name = workspace.monitor and workspace.monitor.name or ""
    local group = byName[name]
    if not group then
      group = { monitor = workspace.monitor, workspaces = {} }
      table.insert(groups, group)
      byName[name] = group
    end
    table.insert(group.workspaces, workspace)
  end
  return groups
end

local function windowTile(window, workspace, width, height, selected, shortcut)
  local windowIdentity = model.token(window)
  local contents = {
    iconFor(window, math.min(24, math.max(16, height - 8))),
    ui.column({ flexGrow = 1, gap = 2, align = "start" }, {
      label(title(window), shortcut and 11 or 13, {
        maxWidth = math.max(32, width - (shortcut and 62 or 38)), maxLines = 2 }),
      label(workspace.key .. (workspace.monitor and (" · " .. workspace.monitor.name) or ""), 10, {
        color = "on_surface", maxWidth = math.max(32, width - (shortcut and 62 or 38)), maxLines = 1 }),
    }),
  }
  if shortcut then
    table.insert(contents, 1, label(shortcut, 11, { width = 17, fontWeight = "bold",
      color = "on_surface" }))
  end
  return ui.dragSource({ key = "overview-window:" .. windowIdentity, dragType = "overview-window",
    payload = windowIdentity, previewAncestor = 0, width = width, height = height,
    enabled = not state.actionPending, tooltip = title(window),
    onClick = function() act("focus", window) end,
  }, { ui.row({ gap = 5, width = width, height = height, paddingH = 5, align = "center",
      fill = selected and "secondary_container" or "surface_container_high",
      radius = 5, clip = true }, contents) })
end

local function recentWindows()
  local windows = model.recentWindows(state.view)
  local query = state.quickQuery or ""
  if query == "" then return windows end
  local filtered = {}
  for _, item in ipairs(windows) do
    if model.matches(item, query) then table.insert(filtered, item) end
  end
  return filtered
end

local function quickSearch(width)
  return ui.row({ key = "overview-window-search-row", width = math.min(300, width), gap = 7, align = "center",
    paddingH = 8, fill = "surface_container_low", radius = 6 }, {
    ui.glyph({ name = "search", size = 17, color = "on_surface_variant" }),
    ui.input({ key = "overview-window-search-" .. tostring(state.generation) .. "-"
        .. tostring(state.quickSearchGeneration or 0), value = "",
      placeholder = tr("search_windows"), fontSize = 13, focus = true, flexGrow = 1,
      onChange = function(value)
        local text = type(value) == "string" and value or ""
        if state.quickQuery == "" and text:match("^%d$") then
          local index = text == "0" and 10 or tonumber(text)
          if index then state.quickIndex = index end
          -- A bare digit remains the direct 1–9 / 0 selection shortcut.
          -- Remounting clears the uncontrolled native input without losing focus.
          state.quickSearchGeneration = (state.quickSearchGeneration or 0) + 1
          render()
          return
        end
        state.quickQuery = text
        state.quickIndex = 1
        render()
      end }),
  })
end

-- The host bounds the surface with a numeric width. Size the strip inside it.
local function quickSwitcherView(width)
  local recent = recentWindows()
  state.quickIndex = math.max(1, math.min(state.quickIndex or 1, #recent))
  local capacity = math.max(1, math.min(8, math.floor((width + 7) / 85)))
  local page, pages, first, last = model.switcherPage(state.quickIndex, #recent, capacity)
  local stripWidth = math.min(width, math.max(state.searchOpen and 300 or 210,
    math.max(0, last - first + 1) * 85 - 7))
  local tiles = {}
  for index = first, last do
    local window = recent[index].window
    local selected = index == state.quickIndex
    table.insert(tiles, ui.column({ key = "capsule:" .. model.token(window),
      width = 78, height = 87, radius = 15, align = "center", justify = "center",
      fill = selected and "primary_container" or nil,
      border = selected and "primary" or nil, borderWidth = selected and 2 or 0,
      tooltip = title(window), onClick = function() act("focus", window) end }, {
        ui.column({ align = "center", gap = 2 }, {
          iconFor(window, 56),
          label(index <= 10 and tostring(index % 10) or " ", 11,
            { color = "on_surface", fontWeight = selected and "bold" or "normal" }),
        }),
      }))
  end
  local body = {}
  if state.searchOpen then table.insert(body, quickSearch(stripWidth)) end
  if #recent == 0 then
    table.insert(body, label(tr(state.quickQuery ~= "" and "no_matching_windows" or "no_open_windows"), 14))
  else
    table.insert(body, ui.row({ gap = 7, align = "center", justify = "center" }, tiles))
    local item = recent[state.quickIndex]
    local window, ws = item.window, item.workspace
    local destination = (ws.special and tr("special_space") .. " " .. workspaceName(ws) or workspaceName(ws))
      .. (ws.monitor and " · " .. ws.monitor.name or "")
    table.insert(body, label(title(window), 16, { maxWidth = math.min(stripWidth, 420), maxLines = 1,
      fontWeight = "bold" }))
    table.insert(body, label(destination, 12, { color = "on_surface_variant", maxWidth = stripWidth, maxLines = 1 }))
    local actions = {}
    if pages > 1 then
      local function turn(step)
        state.quickIndex = (math.min(pages, math.max(1, page + step)) - 1) * capacity + 1
        render()
      end
      table.insert(actions, ui.button({ glyph = "arrow-left", variant = "ghost", controlSize = "sm",
        tooltip = tr("previous_page"), enabled = page > 1, onClick = function() turn(-1) end }))
      table.insert(actions, label(page .. " / " .. pages, 12))
      table.insert(actions, ui.button({ glyph = "arrow-right", variant = "ghost", controlSize = "sm",
        tooltip = tr("next_page"), enabled = page < pages, onClick = function() turn(1) end }))
    end
    if not state.searchOpen then
      table.insert(actions, ui.button({ key = "switcher-search", glyph = "search", tooltip = tr("search_windows"),
        variant = "ghost", controlSize = "sm", onClick = function() state.searchOpen = true; render() end }))
    end
    if not ws.special and window.fullscreen == 0 then
      table.insert(actions, ui.button({ glyph = "minus", tooltip = tr("minimize"), variant = "ghost",
        enabled = not state.actionPending, controlSize = "sm", onClick = function() act("minimize", window, ws) end }))
    end
    table.insert(actions, ui.button({ key = "switcher-close-window", glyph = "close",
      text = tr("close_window"), variant = "ghost",
      enabled = not state.actionPending, controlSize = "sm", onClick = function() act("close", window) end }))
    table.insert(body, ui.row({ gap = 3, align = "center", justify = "center" }, actions))
  end
  return ui.column({ key = "overview-quick-switcher", gap = 6, align = "center", padding = 8 }, body)
end

local function desktopWorkspace(workspace, width, height)
  local windows = workspace.windows
  local columns = width >= 270 and 2 or 1
  local rowsVisible = math.max(1, math.min(2, math.floor((height - 37) / 28)))
  local limit = math.min(#windows, columns * rowsVisible)
  local rows = {}
  if #windows > 0 then
    local rowCount = math.ceil(limit / columns)
    local tileHeight = math.max(24, math.floor((height - 37) / rowCount))
    local tileWidth = math.floor((width - 18 - (columns - 1) * 4) / columns)
    for first = 1, limit, columns do
      local cells = {}
      for offset = 0, columns - 1 do
        local window = windows[first + offset]
        if window then table.insert(cells, windowTile(window, workspace, tileWidth, tileHeight,
          window.address == state.view.focused)) end
      end
      table.insert(rows, ui.row({ gap = 4, align = "center" }, cells))
    end
    if #windows > limit then
      table.insert(rows, ui.label({ text = "+" .. tostring(#windows - limit), fontSize = 9,
        color = "on_surface_variant", maxLines = 1 }))
    end
  end
  local card = ui.column({ key = "workspace-card:" .. workspace.key, width = width, height = height,
    padding = 7, gap = 4, align = "stretch", clip = true,
    fill = workspace.active and "surface_container_high" or "surface_container_low",
    border = workspace.key == state.selection and "primary" or "outline_variant",
    borderWidth = workspace.key == state.selection and 2 or 1, radius = 7,
    tooltip = workspaceName(workspace),
    onClick = function() act("workspace", nil, workspace) end,
  }, {
    ui.row({ gap = 5, align = "center" }, {
      ui.label({ text = workspaceName(workspace), fontSize = 13, fontWeight = "bold",
        flexGrow = 1, maxWidth = width - 47, maxLines = 1 }),
      ui.label({ text = tostring(#windows), fontSize = 12, color = "on_surface_variant" }),
    }),
    ui.column({ gap = 3, align = "stretch" }, rows),
  })
  return ui.dropZone({ key = "workspace-drop:" .. workspace.key,
    accepts = { "overview-window" }, value = workspace.key, onDrop = "onOverviewDrop",
    width = width, height = height, enabled = not state.actionPending,
  }, { card })
end

local function desktopStrip(groups, width)
  local columns = {}
  local groupGap = 18
  local groupWidth = math.floor((width - groupGap * math.max(0, #groups - 1)) / math.max(1, #groups))
  for _, group in ipairs(groups) do
    local workspaces, empty = {}, {}
    for _, workspace in ipairs(group.workspaces) do
      table.insert(#workspace.windows == 0 and empty or workspaces, workspace)
    end
    local contentWidth = groupWidth - 20
    local workspaceColumns = math.min(4, math.max(1, math.floor((contentWidth + 8) / 176)))
    local rowCount = math.max(1, math.ceil(#workspaces / workspaceColumns))
    local cardHeight = rowCount <= 2 and 112 or 88
    local cards = {}
    for first = 1, #workspaces, workspaceColumns do
      local row = {}
      for index = first, math.min(#workspaces, first + workspaceColumns - 1) do
        local cardWidth = math.floor((contentWidth - (workspaceColumns - 1) * 6) / workspaceColumns)
        table.insert(row, desktopWorkspace(workspaces[index], cardWidth, cardHeight))
      end
      table.insert(cards, ui.row({ gap = 6, align = "start" }, row))
    end
    for _, workspace in ipairs(empty) do
      table.insert(cards, desktopWorkspace(workspace, math.min(contentWidth, 172), 36))
    end
    table.insert(columns, ui.column({ width = groupWidth, gap = 8, padding = 10,
      fill = "surface_container_low", radius = 8, align = "stretch" }, {
      ui.row({ gap = 5, align = "center" }, {
        ui.label({ text = group.monitor and group.monitor.name or tr("other_workspaces"),
          flexGrow = 1, fontSize = 15, fontWeight = "bold", maxLines = 1 }),
        ui.button({ text = "+", width = 34, fontSize = 17, controlSize = "sm", variant = "outline",
          tooltip = tr("new_workspace"), enabled = group.monitor ~= nil and not state.actionPending,
          onClick = function() act("new_workspace", nil, { monitor = group.monitor,
            newId = model.firstFreeWorkspaceId(state.view) }) end }),
      }),
      ui.column({ gap = 6, align = "stretch" }, cards),
    }))
  end
  return ui.row({ key = "overview-desktop-strip", gap = groupGap, align = "start" }, columns)
end

local function selectedActions(window, workspace)
  if not window then return nil end
  local actions = {}
  if workspace and not workspace.special and window.fullscreen == 0 then
    table.insert(actions, ui.button({ text = tr("minimize"), variant = "ghost", controlSize = "sm",
      enabled = not state.actionPending, onClick = function() act("minimize", window, workspace) end }))
  end
  table.insert(actions, ui.button({ text = tr("close_window"), variant = "ghost", controlSize = "sm",
    enabled = not state.actionPending, onClick = function() act("close", window) end }))
  return ui.row({ key = "overview-window-actions", gap = 4, align = "center",
    paddingH = 7, paddingV = 3, fill = "surface_container_low", radius = 5 }, {
    iconFor(window, 18),
    ui.label({ text = title(window), fontSize = 11, flexGrow = 1, maxWidth = 500, maxLines = 1 }),
    ui.row({ gap = 4, align = "center" }, actions),
  })
end

function onOverviewDrop(payload, destinationKey)
  if not state.open or state.actionPending or type(payload) ~= "string" then return end
  local destination, source
  for _, workspace in ipairs(state.view and state.view.workspaces or {}) do
    if workspace.key == tostring(destinationKey) then destination = workspace end
    for _, window in ipairs(workspace.windows) do
      if model.token(window) == payload then source = window end
    end
  end
  if source and destination and not destination.special then act("move", source, destination) end
end

function render()
  local host = state.view and state.view.monitors[state.viewportMonitor]
  local bounds = model.monitorBounds(host)
  local width = math.min(920, (bounds and bounds.w or 900) - 30)
  local layout = overviewLayout()
  if layout == "quick_switcher" then
    local children = {}
    if state.error or state.fetchError then
      table.insert(children, label(state.error or state.fetchError, 13, { color = "error", maxLines = 2 }))
    end
    table.insert(children, state.view and quickSwitcherView(math.min(744, width) - 56) or label(tr("loading"), 14))
    panel.render(ui.column({ gap = 4, padding = 3, align = "center" }, children))
    return
  end
  local groups = outputGroups()
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      label(tr(layoutLabels[layout]), 21, { fontWeight = "bold", flexGrow = 1, maxLines = 1 }),
      ui.button({ glyph = "refresh", variant = "ghost", controlSize = "sm", tooltip = tr("refresh"),
        onClick = refreshOverview }),
      ui.button({ glyph = "close", variant = "ghost", controlSize = "sm", tooltip = tr("close"),
        onClick = function() panel.close() end }),
    }),
  }
  local err = state.fetchError or state.error
  if err then table.insert(children, label(err, 13, { color = "error", maxLines = 2 })) end
  local minimized = minimizedSection()
  if minimized then table.insert(children, minimized) end
  local special = specialSection()
  if special then table.insert(children, special) end
  if not state.view then
    table.insert(children, label(state.pending and tr("loading") or tr("none_available"), 14))
    table.insert(children, ui.button({ text = tr("try_again"), onClick = refreshOverview,
      controlSize = "sm", variant = "outline" }))
  elseif #groups == 0 then
    table.insert(children, label(state.pending and tr("loading") or tr("none_available"), 14))
  else
    table.insert(children, desktopStrip(groups, width - 56))
    local selectedWorkspace = current()
    local selected = selectedWorkspace and selectedWindow(selectedWorkspace)
    local actions = selectedActions(selected, selectedWorkspace)
    if actions then table.insert(children, actions) end
    table.insert(children, ui.label({ text = tr("keyboard_hint_desktop"), fontSize = 13,
      color = "on_surface", maxLines = 2, paddingH = 8, paddingV = 5,
      fill = "surface_container_high", radius = 5 }))
  end
  panel.render(ui.column({ gap = 9, padding = 14, align = "stretch", flexGrow = 1 }, children))
end

function onKey(chord, pressed)
  if not pressed or not state.view or type(chord) ~= "string" then return end
  if chord == "Escape" then panel.close(); return end
  if overviewLayout() == "quick_switcher" then
    if chord == "slash" and not state.searchOpen then state.searchOpen = true; render(); return end
    local recent = recentWindows()
    if #recent == 0 then return end
    if chord:match("^[1-9]$") or chord == "0" then
      local index = chord == "0" and 10 or tonumber(chord)
      if recent[index] then state.quickIndex = index; render() end
      return
    end
    if chord == "Tab" or chord == "right" or chord == "down" then
      state.quickIndex = (math.min(state.quickIndex or 1, #recent) % #recent) + 1
      render()
    elseif chord == "Shift+ISO_Left_Tab" or chord == "Shift+Tab"
        or chord == "left" or chord == "up" then
      state.quickIndex = ((math.max(state.quickIndex or 1, 1) - 2) % #recent) + 1
      render()
    elseif chord == "Return" then
      local item = recent[math.max(1, math.min(state.quickIndex or 1, #recent))]
      if item then act("focus", item.window) end
    end
    return
  end
  local workspaces = model.activeWorkspaces(state.view)
  if #workspaces == 0 then return end
  if chord:match("^[1-9]$") or chord == "0" then
    local index = chord == "0" and 10 or tonumber(chord)
    if workspaces[index] then choose(workspaces[index]) end
    return
  end
  local workspace = current()
  if not workspace then return end
  if chord == "left" or chord == "right" then
    local index = 1
    for i, item in ipairs(workspaces) do if item.key == workspace.key then index = i; break end end
    choose(workspaces[math.max(1, math.min(#workspaces, index + (chord == "right" and 1 or -1)))])
  elseif chord == "up" or chord == "down" then
    if #workspace.windows == 0 then return end
    local index = chord == "down" and 0 or #workspace.windows + 1
    for i, window in ipairs(workspace.windows) do
      if state.window == model.token(window) then index = i; break end
    end
    chooseWindow(workspace.windows[math.max(1, math.min(#workspace.windows,
      index + (chord == "down" and 1 or -1)))], workspace)
  elseif chord == "Return" then
    local window = selectedWindow(workspace)
    if window then act("focus", window) else act("workspace", nil, workspace) end
  end
end

local relevant = { workspacev2 = true, focusedmon = true, activewindowv2 = true,
  openwindow = true, closewindow = true, movewindowv2 = true, fullscreen = true,
  monitoraddedv2 = true, monitorremoved = true, monitorlayout = true, configreloaded = true,
  changefloatingmode = true, windowtitlev2 = true, createworkspacev2 = true, destroyworkspacev2 = true,
  renameworkspace = true, moveworkspacev2 = true, activespecialv2 = true }

function onOpen()
  state.open = true
  state.restoreFocus = true
  state.restoreTarget = nil
  state.restoreTargetCaptured = false
  state.generation = state.generation + 1
  state.selection, state.window, state.view, state.error, state.fetchError = nil, nil, nil, nil, nil
  state.quickQuery = ""
  state.searchOpen = false
  state.quickSearchGeneration = (state.quickSearchGeneration or 0) + 1
  state.quickIndex = 1
  state.viewportMonitor = nil
  state.pending, state.actionPending, state.refreshAgain = false, false, false
  state.snapshot = nil
  -- The event stream does not report every floating move or resize.
  panel.setWantsSecondTicks(true)
  state.subscription = noctalia.compositor.subscribe({}, function(event)
    if event == "reset" then state.view = nil end
    if event == "reset" or relevant[event] then refreshOverview() end
  end)
  refreshOverview()
  render()
end

function onClose()
  state.open = false
  panel.setWantsSecondTicks(false)
  state.generation = state.generation + 1
  if state.subscription then noctalia.compositor.unsubscribe(state.subscription) end
  state.subscription, state.view = nil, nil
  if state.restoreFocus and state.restoreTarget then
    -- Exclusive layer panels can leave Hyprland without an active client when
    -- dismissed. Restore only the client captured from the opening IPC
    -- snapshot, and only while its full identity and monitor still match.
    local target = state.restoreTarget
    local selector = string.format("%q", "address:" .. target.address)
    local class = string.format("%q", target.class)
    local code = 'local active=hl.get_active_window(); if active==nil then '
      .. 'local live=hl.get_window(' .. selector .. '); '
      .. 'if live and live.mapped and live.pid==' .. tostring(target.pid)
      .. ' and live.initial_class==' .. class .. ' and live.monitor '
      .. 'and live.monitor.id==' .. tostring(target.monitor) .. ' then '
      .. 'hl.dispatch(hl.dsp.focus({window=' .. selector .. '})) end end'
    noctalia.runAsync({ "hyprctl", "eval", code })
  end
  state.restoreTarget = nil
  state.restoreTargetCaptured = false
  state.restoreFocus = false
end

function update()
  refreshOverview()
end

function onConfigChanged()
  if state.open then render() end
end
