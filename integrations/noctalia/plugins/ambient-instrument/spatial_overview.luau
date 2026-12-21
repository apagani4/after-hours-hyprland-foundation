local model = require("./workspace-model.luau")
local state = { open = false, generation = 0, selection = nil, window = nil, moving = false,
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
  local name = window.class or window.initialClass or ""
  if name:match("^[%w_%.%-]+$") and #name <= 180 then
    local path = noctalia.appIconPath(name, size)
    if path then return ui.image({ path = path, width = size, height = size, fit = "contain" }) end
  end
  return ui.glyph({ name = "app-window", size = size, color = "on_surface_variant" })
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

local function minimizedSection()
  local windows = state.view and state.view.minimized or {}
  if #windows == 0 then return nil end
  local rows = {}
  for _, window in ipairs(windows) do
    local origin = type(window.originWorkspace) == "string" and window.originWorkspace ~= ""
      and window.originWorkspace or tr("origin_unknown")
    local originMonitor = type(window.originMonitor) == "string" and window.originMonitor or ""
    if originMonitor ~= "" then origin ..= " · " .. originMonitor end
    table.insert(rows, ui.row({ key = "minimized:" .. model.token(window), gap = 8,
      align = "center", paddingH = 8, paddingV = 5, fill = "surface_container_high",
      radius = 6 }, {
      iconFor(window, 20),
      ui.column({ flexGrow = 1, gap = 1, align = "start" }, {
        ui.label({ text = title(window), fontSize = 12, maxLines = 1 }),
        ui.label({ text = origin, fontSize = 10, color = "on_surface_variant", maxLines = 1 }),
      }),
      ui.button({ text = tr("restore_minimized"), variant = "outline", controlSize = "sm",
        enabled = not state.actionPending, onClick = function() restoreMinimized(window) end }),
    }))
  end
  return ui.column({ gap = 5, padding = 8, fill = "surface_container_low",
    border = "outline_variant", borderWidth = 1, radius = 7 }, {
    ui.label({ text = tr("minimized") .. " · " .. tostring(#windows), fontSize = 13,
      fontWeight = "bold" }),
    ui.scroll({ key = "overview-minimized", height = 100, gap = 4, align = "stretch" }, rows),
  })
end

local function specialSection()
  local rows = {}
  for _, workspace in ipairs(state.view and state.view.workspaces or {}) do
    if workspace.special and #workspace.windows > 0 then
      for _, window in ipairs(workspace.windows) do
        local target = window
        table.insert(rows, ui.button({ key = "special-window:" .. model.token(target),
          variant = "ghost", enabled = not state.actionPending,
          onClick = function() act("focus", target) end,
        }, { ui.row({ gap = 8, align = "center", paddingH = 8, paddingV = 5,
            fill = "surface_container_high", radius = 6 }, {
            iconFor(target, 20),
            ui.column({ flexGrow = 1, gap = 1, align = "start" }, {
              ui.label({ text = title(target), fontSize = 12, maxLines = 1 }),
              ui.label({ text = workspaceName(workspace), fontSize = 10,
                color = "on_surface_variant", maxLines = 1 }),
            }),
            ui.label({ text = tr("special_open"), fontSize = 10, color = "on_surface_variant" }),
          }) }))
      end
    end
  end
  if #rows == 0 then return nil end
  return ui.column({ gap = 4, padding = 8, fill = "surface_container_low",
    border = "outline_variant", borderWidth = 1, radius = 7 }, {
    ui.label({ text = tr("special_workspaces"), fontSize = 13, fontWeight = "bold" }),
    ui.column({ gap = 3, align = "stretch" }, rows),
  })
end

local layoutLabels = {
  lanes = "layout_lanes",
  focus_strip = "layout_focus_strip",
  storyboard = "layout_storyboard_experimental",
}

local function overviewLayout()
  local value = noctalia.getConfig("overview_layout") or "lanes"
  return layoutLabels[value] and value or "lanes"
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

local function workspaceStrip(groups)
  local rows = {}
  for _, group in ipairs(groups) do
    local children = {
      ui.label({ text = group.monitor and group.monitor.name or tr("other_workspaces"),
        width = 90, fontSize = 11, color = "on_surface_variant", maxLines = 1 }),
    }
    for _, workspace in ipairs(group.workspaces) do
      local count = #workspace.windows
      table.insert(children, ui.button({ key = "workspace-chip:" .. workspace.key,
        text = workspace.key .. (count > 0 and (" · " .. tostring(count)) or ""),
        width = 56, controlSize = "sm", fontSize = 11,
        variant = state.selection == workspace.key and "secondary" or "ghost",
        tooltip = workspaceName(workspace), onClick = function() choose(workspace) end }))
    end
    table.insert(children, ui.button({ key = "workspace-new:" ..
      (group.monitor and group.monitor.name or "other"), text = "+", width = 34,
      controlSize = "sm", variant = "ghost", tooltip = tr("new_workspace"),
      enabled = group.monitor ~= nil and not state.actionPending,
      onClick = function()
        act("new_workspace", nil, { monitor = group.monitor,
          newId = model.firstFreeWorkspaceId(state.view) })
      end }))
    table.insert(rows, ui.row({ gap = 4, align = "center" }, children))
  end
  return ui.column({ gap = 3, align = "stretch" }, rows)
end

local function windowPreview(window, workspace, width, height)
  local windowIdentity = model.token(window)
  local children = { iconFor(window, math.min(20, math.max(13, height - 8))) }
  if width >= 62 then
    table.insert(children, ui.label({ text = title(window), fontSize = width < 130 and 10 or 11,
      color = window.address == state.view.focused and "on_primary_container" or "on_surface",
      maxWidth = math.max(30, width - 34), maxLines = 1 }))
  end
  return ui.dragSource({ key = "overview-window:" .. windowIdentity, dragType = "overview-window",
    payload = windowIdentity, previewAncestor = 0, width = width, height = height,
    enabled = not state.actionPending,
    onClick = function()
      if state.window == windowIdentity then act("focus", window) else chooseWindow(window, workspace) end
    end,
    tooltip = title(window),
  }, { ui.row({ gap = 4, width = width, height = height, paddingH = 5, align = "center",
      fill = state.window == windowIdentity and "secondary_container" or "surface_container_high",
      radius = 4, clip = true }, children) })
end

local function workspaceCard(workspace, width, height)
  local windows = workspace.windows
  local innerHeight = math.max(28, height - 40)
  local columns = width >= 300 and 2 or 1
  local rowsVisible = math.max(1, math.min(3, math.floor((innerHeight - 22) / 28)))
  local limit = math.min(#windows, columns * rowsVisible)
  local rows = {}
  if #windows == 0 then
    rows[1] = ui.label({ text = tr("empty_workspace"), fontSize = 12,
      color = "on_surface_variant", maxLines = 1 })
  else
    local rowCount = math.ceil(limit / columns)
    local overflow = #windows > limit
    local rowSpace = innerHeight - (overflow and 24 or 0) - 12
    local tileHeight = math.max(24, math.min(54, math.floor(rowSpace / rowCount)))
    local tileWidth = math.floor((width - 20 - (columns - 1) * 5) / columns)
    for index = 1, limit, columns do
      local cells = {}
      for offset = 0, columns - 1 do
        local window = windows[index + offset]
        if window then table.insert(cells, windowPreview(window, workspace, tileWidth, tileHeight)) end
      end
      table.insert(rows, ui.row({ gap = 5, align = "center", height = tileHeight }, cells))
    end
    if overflow then
      table.insert(rows, ui.label({ text = "+" .. tostring(#windows - limit) .. " " .. tr("windows"),
        fontSize = 10, color = "on_surface_variant", maxLines = 1 }))
    end
  end
  local heading = workspaceName(workspace)
  if workspace.monitor then heading ..= " · " .. workspace.monitor.name end
  local titleWidth = math.max(28, width - (width < 160 and 18 or (width < 300 and 36 or 90)))
  local header = {
    ui.label({ text = heading, fontSize = width < 160 and 9 or 12, fontWeight = "bold",
      flexGrow = 1, maxWidth = titleWidth, maxLines = 1 }),
  }
  if width >= 160 then
    table.insert(header, ui.button({ text = width < 300 and "↗" or tr("go_to_workspace"),
      variant = "ghost", controlSize = "sm", enabled = not workspace.special and not state.actionPending,
      onClick = function() act("workspace", nil, workspace) end }))
  end
  local card = ui.column({ key = "workspace-card-content:" .. workspace.key,
    width = width, height = height, padding = 9, gap = 5, align = "stretch", clip = true,
    fill = workspace.active and "surface_container_high" or "surface_container_low",
    border = workspace.key == state.selection and "primary" or "outline_variant",
    borderWidth = workspace.key == state.selection and 2 or 1, radius = 9,
    onClick = function() choose(workspace) end,
  }, {
    ui.row({ gap = 4, align = "center" }, header),
    ui.column({ gap = 4, height = innerHeight, align = "stretch", justify = "center" }, rows),
  })
  return ui.dropZone({ key = "workspace-drop:" .. workspace.key,
    accepts = { "overview-window" }, value = workspace.key, onDrop = "onOverviewDrop",
    width = width, height = height, enabled = not workspace.special and not state.actionPending,
  }, { card })
end

local function lanesView(groups, width)
  local body = {}
  local cardWidth = math.floor((width - 24) / 2)
  local cardHeight = math.floor(cardWidth * 9 / 16)
  for _, group in ipairs(groups) do
    if #group.workspaces > 0 then
      table.insert(body, ui.label({ text = group.monitor and group.monitor.name or tr("other_workspaces"),
        fontSize = 13, fontWeight = "bold", color = "on_surface_variant" }))
      for index = 1, #group.workspaces, 2 do
        local row = { workspaceCard(group.workspaces[index], cardWidth, cardHeight) }
        if group.workspaces[index + 1] then
          table.insert(row, workspaceCard(group.workspaces[index + 1], cardWidth, cardHeight))
        else
          table.insert(row, ui.spacer({ flexGrow = 1 }))
        end
        table.insert(body, ui.row({ gap = 10, align = "start" }, row))
      end
    end
  end
  return ui.scroll({ key = "overview-lanes", gap = 8, flexGrow = 1, align = "stretch" }, body)
end

local function focusStripView(groups, width)
  local selected = current()
  local body = {}
  for _, group in ipairs(groups) do
    local children = {}
    if group.monitor then
      table.insert(children, ui.label({ text = group.monitor.name, width = 74, fontSize = 10,
        color = "on_surface_variant", maxLines = 1 }))
    end
    for _, workspace in ipairs(group.workspaces) do
      if not selected or workspace.key ~= selected.key then
        local first = workspace.windows[1]
        table.insert(children, ui.column({ key = "focus-mini:" .. workspace.key, width = 86,
          height = 52, gap = 2, padding = 5, align = "center", justify = "center",
          fill = "surface_container_high", radius = 6, border = "outline_variant", borderWidth = 1,
          onClick = function() choose(workspace) end,
        }, {
          first and iconFor(first, 17) or ui.glyph({ name = "layout-dashboard", size = 16,
            color = "on_surface_variant" }),
          ui.label({ text = workspace.key .. " · " .. tostring(#workspace.windows), fontSize = 9,
            maxWidth = 78, maxLines = 1 }),
        }))
      end
    end
    table.insert(children, ui.button({ text = "+", width = 30, controlSize = "sm", variant = "ghost",
      tooltip = tr("new_workspace"), enabled = group.monitor ~= nil and not state.actionPending,
      onClick = function() act("new_workspace", nil, { monitor = group.monitor,
        newId = model.firstFreeWorkspaceId(state.view) }) end }))
    if #children > (group.monitor and 1 or 0) then
      table.insert(body, ui.row({ gap = 5, align = "center" }, children))
    end
  end
  if selected then
    local cardWidth = math.min(width - 20, 650)
    local cardHeight = math.floor(cardWidth * 9 / 16)
    table.insert(body, ui.column({ align = "center", flexGrow = 1, justify = "center" }, {
      workspaceCard(selected, cardWidth, cardHeight),
    }))
  end
  return ui.column({ key = "overview-focus-strip", gap = 12, flexGrow = 1, align = "stretch" }, body)
end

local function storyboardView(groups, width)
  local body = {}
  for _, group in ipairs(groups) do
    if #group.workspaces > 0 then
      table.insert(body, ui.label({ text = group.monitor and group.monitor.name or tr("other_workspaces"),
        fontSize = 12, fontWeight = "bold", color = "on_surface_variant" }))
      local gap = 6
      local perRow = math.min(5, #group.workspaces)
      local cardWidth = math.min(220,
        math.floor((width - (gap * (perRow - 1))) / perRow))
      local cardHeight = math.floor(cardWidth * 9 / 16)
      for first = 1, #group.workspaces, perRow do
        local row = {}
        for index = first, math.min(#group.workspaces, first + perRow - 1) do
          table.insert(row, workspaceCard(group.workspaces[index], cardWidth, cardHeight))
        end
        table.insert(body, ui.row({ gap = gap, align = "start" }, row))
      end
    end
  end
  return ui.scroll({ key = "overview-storyboard", gap = 10, flexGrow = 1, align = "stretch" }, body)
end

local workspaceDestinations

local function selectionControls(workspace)
  local window = selectedWindow(workspace)
  if not window then
    return ui.row({ gap = 8, align = "center" }, {
      ui.label({ text = workspaceName(workspace), fontSize = 13, fontWeight = "medium", flexGrow = 1 }),
      ui.button({ text = tr("go_to_workspace"), variant = "outline", controlSize = "sm",
        enabled = not workspace.special and not state.actionPending,
        onClick = function() act("workspace", nil, workspace) end }),
    })
  end
  local controls = {
    ui.button({ text = tr("open_window"), variant = "primary", controlSize = "sm",
      enabled = not state.actionPending, onClick = function() act("focus", window) end }),
    ui.button({ text = tr("move"), variant = "ghost", controlSize = "sm",
      enabled = not state.actionPending, onClick = function() state.moving = not state.moving; render() end }),
    ui.button({ text = tr("close_window"), variant = "ghost", controlSize = "sm",
      enabled = not state.actionPending, onClick = function() act("close", window) end }),
  }
  if not workspace.special and window.fullscreen == 0 then
    table.insert(controls, 2, ui.button({ text = tr("minimize"), variant = "ghost", controlSize = "sm",
      enabled = not state.actionPending, onClick = function() act("minimize", window, workspace) end }))
  end
  local children = {
    iconFor(window, 20),
    ui.label({ text = title(window), fontSize = 12, flexGrow = 1, maxLines = 1,
      maxWidth = 320 }),
    ui.row({ gap = 5, align = "center" }, controls),
  }
  local rows = { ui.row({ key = "overview-selection-controls", gap = 7, align = "center",
    paddingH = 8, paddingV = 5, fill = "surface_container_low", radius = 7 }, children) }
  if state.moving then
    table.insert(rows, ui.row({ gap = 5, align = "center" }, workspaceDestinations(workspace)))
  end
  return ui.column({ gap = 4, align = "stretch" }, rows)
end

workspaceDestinations = function(workspace)
  local items = {}
  for _, target in ipairs(model.activeWorkspaces(state.view)) do
    if target.key ~= workspace.key and not target.special then
      table.insert(items, ui.button({ text = workspaceName(target), variant = "ghost", controlSize = "sm",
        enabled = not state.actionPending, onClick = function()
          local window = selectedWindow(workspace)
          if window then act("move", window, target) end
        end }))
    end
  end
  if #items == 0 then items[1] = ui.label({ text = tr("open_another_workspace"), fontSize = 11,
    color = "on_surface_variant", maxLines = 1 }) end
  return items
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
  local workspace = current()
  local layout = overviewLayout()
  local groups = outputGroups()
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      label(tr("title"), 23, { fontWeight = "bold", flexGrow = 1 }),
      ui.label({ text = tr(layoutLabels[layout]), fontSize = 11, color = "on_surface_variant",
        maxWidth = 210, maxLines = 1 }),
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
    if layout ~= "focus_strip" then table.insert(children, workspaceStrip(groups)) end
    table.insert(children, label(tr("preview_fallback"), 10, { color = "on_surface_variant", maxLines = 1 }))
    local view = layout == "focus_strip" and focusStripView(groups, width - 32)
      or layout == "storyboard" and storyboardView(groups, width - 32)
      or lanesView(groups, width - 32)
    table.insert(children, view)
    if workspace then table.insert(children, selectionControls(workspace)) end
    table.insert(children, label(tr("keyboard_hint"), 10,
      { color = "on_surface_variant", maxLines = 1 }))
  end
  panel.render(ui.column({ gap = 9, padding = 14, align = "stretch", flexGrow = 1 }, children))
end

function onKey(chord, pressed)
  if not pressed or not state.view or type(chord) ~= "string" then return end
  if chord == "Escape" then panel.close(); return end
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
