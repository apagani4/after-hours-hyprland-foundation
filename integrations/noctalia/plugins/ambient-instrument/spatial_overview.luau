-- After Hours spatial workspace experience for Noctalia 5.6.
--
-- This is deliberately a navigation surface, not a second window manager.
-- It reads Hyprland's live JSON state and issues only fixed hyprctl argv with
-- identities freshly checked against the compositor immediately before an
-- action. Thumbnail capture remains owned by the native dock gallery; the
-- overview uses metadata and compositor geometry so it does not create a
-- second capture service or a permanent image cache.

local state = {
  open = false,
  loading = false,
  error = "",
  monitors = {},
  workspaces = {},
  clients = {},
  selectedWorkspace = nil,
  selectedWindow = nil,
  generation = 0,
  refreshInFlight = false,
  refreshAgain = false,
}

local function text(value, fallback)
  if value == nil or tostring(value) == "" then return fallback or "—" end
  return tostring(value)
end

local function number(value, fallback)
  return tonumber(value) or fallback or 0
end

local function idOf(value)
  return tostring(value or "")
end

local function windowSelector(address)
  -- Hyprland 0.55+ evaluates Lua dispatch expressions. Keep the selector
  -- constrained to a compositor-provided hexadecimal address before placing
  -- it in that expression; never pass titles, classes, or user text through
  -- this path.
  if not string.match(address, "^0x[%da-fA-F]+$") then return nil end
  return "address:" .. address
end

local function focusExpression(selector)
  return 'hl.dsp.focus({ window = "' .. selector .. '" })'
end

local function closeExpression(selector)
  return 'hl.dsp.window.close({ window = "' .. selector .. '" })'
end

local function decode(result)
  if result == nil or result.exitCode ~= 0 then
    return nil, "Hyprland did not return the requested state."
  end
  local value, err = noctalia.json.decode(result.stdout or "")
  if value == nil then return nil, text(err, "Invalid compositor JSON.") end
  return value, nil
end

local function refresh()
  if not state.open then return end
  if state.refreshInFlight then
    state.refreshAgain = true
    return
  end

  state.loading = true
  state.error = ""
  state.refreshInFlight = true
  state.refreshAgain = false
  state.generation = state.generation + 1
  local generation = state.generation
  local pending = 3
  local nextAgain = false

  local function complete()
    if generation ~= state.generation then return end
    pending = pending - 1
    if pending == 0 then
      state.loading = false
      state.refreshInFlight = false
      nextAgain = state.refreshAgain
      state.refreshAgain = false
      if state.open then render() end
      if nextAgain then refresh() end
    end
  end

  local function request(endpoint, assign)
    noctalia.runAsync({ "hyprctl", "-j", endpoint }, function(result)
      if generation ~= state.generation then return end
      local value, err = decode(result)
      if value == nil then
        state.error = err
      else
        assign(value)
      end
      complete()
    end)
  end

  request("monitors", function(value) state.monitors = value end)
  request("workspaces", function(value) state.workspaces = value end)
  request("clients", function(value) state.clients = value end)
  render()
end

local function workspaceId(workspace)
  return number(workspace and workspace.id, 0)
end

local function workspaceForClient(client)
  return number(client and client.workspace and client.workspace.id, 0)
end

local function clientsForWorkspace(workspace)
  local result = {}
  local wanted = workspaceId(workspace)
  for _, client in ipairs(state.clients) do
    if workspaceForClient(client) == wanted then table.insert(result, client) end
  end
  table.sort(result, function(a, b)
    local af = a.focusHistoryID or 999999
    local bf = b.focusHistoryID or 999999
    if af ~= bf then return af < bf end
    return text(a.title, "") < text(b.title, "")
  end)
  return result
end

local function monitorNameForWorkspace(workspace)
  local monitor = text(workspace and workspace.monitor, "unassigned")
  return monitor
end

local function monitorForName(name)
  for _, monitor in ipairs(state.monitors) do
    if text(monitor.name, "") == name then return monitor end
  end
  return nil
end

local function workspaceLabel(workspace)
  local name = text(workspace and workspace.name, nil)
  if name == "" or name == nil then name = tostring(workspaceId(workspace)) end
  return name
end

local function geometryLabel(client)
  local at = client and client.at or {}
  local size = client and client.size or {}
  if at[1] == nil or size[1] == nil then return "Geometry unavailable" end
  return string.format("%d,%d · %d×%d", number(at[1]), number(at[2]), number(size[1]), number(size[2]))
end

local function selectedWorkspaceObject()
  for _, workspace in ipairs(state.workspaces) do
    if workspaceId(workspace) == state.selectedWorkspace then return workspace end
  end
  return state.workspaces[1]
end

local function selectWorkspace(id)
  state.selectedWorkspace = id
  state.selectedWindow = nil
  render()
end

local function verifyClient(address, callback)
  noctalia.runAsync({ "hyprctl", "-j", "clients" }, function(result)
    local clients, err = decode(result)
    if clients == nil then
      state.error = err
      render()
      return
    end
    for _, client in ipairs(clients) do
      if idOf(client.address) == address then
        callback(client)
        return
      end
    end
    state.error = "That window closed before the action was sent."
    refresh()
  end)
end

local function focusClient(address)
  verifyClient(address, function(client)
    local confirmed = idOf(client.address)
    local selector = windowSelector(confirmed)
    if selector == nil then
      state.error = "The compositor returned an invalid window identity."
      render()
      return
    end
    noctalia.runAsync({ "hyprctl", "dispatch", focusExpression(selector) }, function(result)
      if result.exitCode ~= 0 then state.error = "The window could not be focused." end
      refresh()
    end)
  end)
end

local function closeClient(address)
  verifyClient(address, function(client)
    local confirmed = idOf(client.address)
    local selector = windowSelector(confirmed)
    if selector == nil then
      state.error = "The compositor returned an invalid window identity."
      render()
      return
    end
    noctalia.runAsync({ "hyprctl", "dispatch", closeExpression(selector) }, function(result)
      if result.exitCode ~= 0 then state.error = "The window could not be closed." end
      refresh()
    end)
  end)
end

local function focusWorkspace(id)
  for _, workspace in ipairs(state.workspaces) do
    if workspaceId(workspace) == id then
      local workspaceName = tostring(id)
      noctalia.runAsync({ "hyprctl", "dispatch", 'hl.dsp.focus({ workspace = "' .. workspaceName .. '" })' }, function(result)
        if result.exitCode ~= 0 then state.error = "The workspace could not be selected." end
        refresh()
      end)
      return
    end
  end
  state.error = "That workspace changed before the action was sent."
  refresh()
end

local function orderedWorkspaces()
  local result = {}
  for _, workspace in ipairs(state.workspaces) do table.insert(result, workspace) end
  table.sort(result, function(a, b) return workspaceId(a) < workspaceId(b) end)
  return result
end

local function moveSelection(delta)
  local workspaces = orderedWorkspaces()
  if #workspaces == 0 then return end
  local index = 1
  for i, workspace in ipairs(workspaces) do
    if workspaceId(workspace) == state.selectedWorkspace then index = i break end
  end
  index = ((index - 1 + delta) % #workspaces) + 1
  selectWorkspace(workspaceId(workspaces[index]))
end

local function monitorSummary(monitor)
  if monitor == nil then return "No output metadata" end
  return string.format("%s · %dx%d · scale %s", text(monitor.name), number(monitor.width), number(monitor.height), text(monitor.scale, "1"))
end

local function windowRow(client)
  local address = idOf(client.address)
  local focused = client.focusHistoryID == 0
  local title = text(client.title, "Untitled window")
  local app = text(client.class, text(client.initialClass, "Application"))
  local fill = focused and "primary/0.14" or "surface_container/0.56"
  return ui.row({ key = "window-" .. address, gap = 10, padding = 10, radius = 12, fill = fill, align = "center" }, {
    ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
      ui.label({ text = app, fontSize = 12, fontWeight = "bold", color = focused and "primary" or "on_surface" }),
      ui.label({ text = title, fontSize = 13, color = "on_surface", maxLines = 1, maxWidth = 520 }),
      ui.label({ text = geometryLabel(client), fontSize = 10, color = "on_surface_variant" }),
    }),
    ui.button({ text = "Focus", variant = focused and "secondary" or "ghost", controlSize = "sm", onClick = function() focusClient(address) end }),
    ui.button({ glyph = "close", variant = "ghost", controlSize = "sm", tooltip = "Close " .. title, onClick = function() closeClient(address) end }),
  })
end

local function workspaceRail(workspaces)
  local children = {
    ui.label({ text = "WORKSPACES", fontSize = 10, fontWeight = "bold", color = "on_surface_variant" }),
  }
  for _, workspace in ipairs(workspaces) do
    local id = workspaceId(workspace)
    local clients = clientsForWorkspace(workspace)
    local selected = id == state.selectedWorkspace
    local active = workspace.active == true
    local prefix = selected and "●" or (active and "○" or "·")
    table.insert(children, ui.button({
      key = "workspace-" .. tostring(id),
      text = prefix .. "  " .. workspaceLabel(workspace) .. "   " .. tostring(#clients),
      variant = selected and "secondary" or "ghost",
      controlSize = "md",
      tooltip = "Workspace " .. workspaceLabel(workspace),
      onClick = function() selectWorkspace(id) end,
    }))
  end
  return ui.scroll({ width = 186, flexGrow = 1, gap = 6, align = "stretch" }, children)
end

local function selectedWorkspaceContent(workspace)
  if workspace == nil then
    return ui.column({ gap = 12, padding = 18, fill = "surface_container/0.48" }, {
      ui.label({ text = "No workspace state", fontSize = 18, fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = "The compositor has not returned a workspace yet.", fontSize = 13, color = "on_surface_variant" }),
    })
  end
  local clients = clientsForWorkspace(workspace)
  local monitorName = monitorNameForWorkspace(workspace)
  local monitor = monitorForName(monitorName)
  local children = {
    ui.row({ gap = 10, align = "center" }, {
      ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
        ui.label({ text = "Workspace " .. workspaceLabel(workspace), fontSize = 22, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = monitorSummary(monitor), fontSize = 12, color = "on_surface_variant" }),
      }),
      ui.button({ text = "Open", variant = "secondary", controlSize = "sm", onClick = function() focusWorkspace(workspaceId(workspace)) end }),
    }),
    ui.separator({ color = "outline_variant/0.45" }),
    ui.label({ text = #clients == 0 and "Empty workspace" or (#clients .. " windows · live compositor metadata"), fontSize = 11, fontWeight = "bold", color = "on_surface_variant" }),
  }
  if #clients == 0 then
    table.insert(children, ui.column({ gap = 6, padding = 12, fill = "surface_container/0.42", radius = 12 }, {
      ui.label({ text = "Nothing is open here yet.", fontSize = 14, color = "on_surface" }),
      ui.label({ text = "Select Open to move to this workspace.", fontSize = 12, color = "on_surface_variant" }),
    }))
  else
    for _, client in ipairs(clients) do table.insert(children, windowRow(client)) end
  end
  return ui.scroll({ flexGrow = 1, gap = 10, align = "stretch", key = "workspace-content" }, children)
end

function onKey(chord, pressed)
  if not pressed then return end
  if chord == "up" then moveSelection(-1)
  elseif chord == "down" then moveSelection(1)
  elseif chord == "left" or chord == "right" then
    local workspace = selectedWorkspaceObject()
    if workspace ~= nil then
      local clients = clientsForWorkspace(workspace)
      if #clients > 0 then
        local index = 1
        for i, client in ipairs(clients) do if idOf(client.address) == state.selectedWindow then index = i break end end
        index = ((index - 1 + (chord == "right" and 1 or -1)) % #clients) + 1
        state.selectedWindow = idOf(clients[index].address)
        render()
      end
    end
  elseif chord == "Return" then
    focusWorkspace(state.selectedWorkspace)
  elseif chord == "ctrl+Return" then
    if state.selectedWindow ~= nil then focusClient(state.selectedWindow) end
  end
end

function render()
  if state.selectedWorkspace == nil and #state.workspaces > 0 then
    for _, workspace in ipairs(state.workspaces) do
      if workspace.active then state.selectedWorkspace = workspaceId(workspace) break end
    end
    if state.selectedWorkspace == nil then state.selectedWorkspace = workspaceId(state.workspaces[1]) end
  end

  local workspaces = orderedWorkspaces()
  local current = selectedWorkspaceObject()
  local summary = state.loading and "Updating compositor state…" or (tostring(#state.workspaces) .. " workspaces · " .. tostring(#state.clients) .. " windows")
  local body = {
    ui.row({ gap = 14, align = "center" }, {
      ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
        ui.label({ text = "Desktop overview", fontSize = 26, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "A live map of workspaces, outputs and windows", fontSize = 12, color = "on_surface_variant" }),
      }),
      ui.label({ text = summary, fontSize = 11, color = "primary" }),
      ui.button({ glyph = "refresh", variant = "ghost", tooltip = "Refresh desktop state", onClick = refresh }),
      ui.button({ glyph = "close", variant = "ghost", tooltip = "Close desktop overview", onClick = function() panel.close() end }),
    }),
    ui.row({ gap = 14, flexGrow = 1, align = "stretch" }, {
      ui.column({ width = 206, gap = 10, padding = 12, radius = 16, fill = "surface_container/0.48", align = "stretch" }, {
        ui.label({ text = "NAVIGATE", fontSize = 10, fontWeight = "bold", color = "on_surface_variant" }),
        workspaceRail(workspaces),
      }),
      ui.column({ flexGrow = 1, gap = 10, padding = 16, radius = 16, fill = "surface_container/0.34", align = "stretch" }, {
        selectedWorkspaceContent(current),
      }),
    }),
  }
  if state.error ~= "" then
    table.insert(body, ui.label({ text = state.error, fontSize = 11, color = "error", maxLines = 2 }))
  end
  panel.render(ui.column({ fill = "surface_container/0.96", gap = 14, padding = 22, radius = 24, border = "outline_variant/0.45", borderWidth = 1, align = "stretch" }, body))
end

function onOpen(_context)
  state.open = true
  state.error = ""
  render()
  refresh()
end

function onClose()
  state.open = false
  state.selectedWindow = nil
end

function onConfigChanged()
  if state.open then render() end
end

local relevantEvents = {
  workspace = true,
  focusedmon = true,
  activewindow = true,
  openwindow = true,
  closewindow = true,
  movewindow = true,
  fullscreen = true,
  monitoradded = true,
  monitorremoved = true,
  monitorlayout = true,
}

noctalia.compositor.subscribe({}, function(event, _data)
  if event == "reset" then
    state.workspaces = {}
    state.clients = {}
    state.monitors = {}
    state.error = "The compositor connection was reset; refreshing…"
    if state.open then refresh() end
  elseif relevantEvents[event] and state.open then
    refresh()
  end
end)
