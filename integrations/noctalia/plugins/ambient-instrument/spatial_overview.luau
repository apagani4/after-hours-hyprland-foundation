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
  for _, workspace in ipairs(state.view.workspaces) do
    if workspace.key == state.selection then return workspace end
  end
  local index = 1
  for i, workspace in ipairs(state.view.workspaces) do
    if workspace.key == state.view.current then index = i; break end
  end
  local workspace = state.view.workspaces[index]
  state.selection = workspace and workspace.key
  return workspace
end

local function choose(workspace)
  state.selection, state.window, state.moving = workspace.key, nil, false
  state.error = nil
  render()
end

local function chooseWindow(window)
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
      if verb == "focus" or verb == "workspace" then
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

local function rail(available)
  local children, output = {}, nil
  for _, workspace in ipairs(state.view.workspaces) do
    if workspace.monitor ~= output or #children == 0 then
      output = workspace.monitor
      if #children > 0 then table.insert(children, ui.separator({ color = "outline_variant/0.55" })) end
      table.insert(children, label(output and output.name or tr("other_workspaces"), 12, {
        color = "on_surface_variant", fontWeight = "bold", maxLines = 1,
      }))
    end
    local count = #workspace.windows
    local hint = workspace.active and tr("on_screen") or (count == 0 and tr("empty") or tostring(count))
    table.insert(children, ui.button({ key = "workspace:" .. workspace.key,
      text = workspaceName(workspace) .. "  ·  " .. hint, variant = workspace.key == state.selection and "secondary" or "ghost",
      width = available, controlSize = "sm", contentAlign = "start", fontSize = 12,
      onClick = function() choose(workspace) end,
    }))
  end
  return children
end

local function tile(window, rect, cursor, focused)
  local isSelected = model.token(window) == cursor
  local isFocused = window.address == focused
  local fill = window.floating and "surface_bright" or "surface_container_high"
  if isFocused then fill = "primary_container" end
  local children = {}
  local showIcon = rect.w >= 34 and rect.h >= 32
  if showIcon then
    table.insert(children, iconFor(window, rect.w < 110 and 18 or 23))
    if rect.w >= 110 then
      table.insert(children, label(title(window), 12, {
        color = isFocused and "on_primary_container" or "on_surface", maxWidth = rect.w - 52, maxLines = 1,
      }))
    end
  end
  return ui.row({
    key = "tile:" .. model.token(window), width = rect.w, height = rect.h,
    translateX = rect.x, translateY = rect.y, align = "center",
    justify = rect.w < 110 and "center" or "start", gap = 7,
    paddingH = showIcon and rect.w >= 110 and 10 or 0, clip = true, radius = 4,
    fill = fill, border = isSelected and "primary" or "outline_variant",
    borderWidth = isSelected and 2 or 1,
    onClick = function()
      if state.window == model.token(window) then act("focus", window) else chooseWindow(window) end
    end,
  }, children)
end

local function canvas(workspace, width, maxHeight)
  local bounds = model.monitorBounds(workspace.monitor)
  if not bounds then return nil, false end
  local scale = math.min(width / bounds.w, maxHeight / bounds.h)
  local w, h = bounds.w * scale, bounds.h * scale
  local stack, hasFallback = {}, false
  local windows = table.clone(workspace.windows)
  table.sort(windows, function(a, b)
    if a.floating ~= b.floating then return b.floating == true end
    return (a.focusHistoryID or 0) > (b.focusHistoryID or 0)
  end)
  local layoutOffset = 0
  for _, window in ipairs(windows) do
    local r = model.project(window, bounds, w, h)
    if r and r.w >= 2 and r.h >= 2 then
      -- Translations are composited, and move hit targets with their paint.
      -- Subtract each item's regular column position to overlay the true
      -- rectangles, including floating windows. The parent clips to its map.
      r.y = r.y - layoutOffset
      table.insert(stack, tile(window, r, state.window, state.view.focused))
      layoutOffset = layoutOffset + r.h
    else
      hasFallback = true
    end
  end
  if #stack == 0 then
    stack[1] = label(#windows == 0 and tr("empty_workspace") or tr("layout_unavailable"), 14, { color = "on_surface_variant" })
  end
  return ui.column({ key = "map:" .. workspace.key, clip = true, width = w, height = h,
    fill = "surface_container_low", border = "outline_variant", borderWidth = 1, radius = 6,
    align = #windows == 0 and "center" or "start", justify = #windows == 0 and "center" or "start",
  }, stack), hasFallback
end

local function windowList(workspace, wide)
  local result = {}
  for _, window in ipairs(workspace.windows) do
    local selected = model.token(window) == state.window
    local focused = window.address == state.view.focused
    local loc = (window.fullscreen or 0) >= 2 and tr("fullscreen") or window.fullscreen == 1 and tr("maximized")
      or (window.floating and tr("floating") or tr("tiled"))
    if focused then loc = tr("focused") .. " · " .. loc end
    table.insert(result, ui.row({ gap = 9, align = "center", paddingH = 7 }, {
      iconFor(window, 20),
      ui.row({ key = "list:" .. model.token(window), flexGrow = 1, align = "center",
        height = 32, paddingH = 7, radius = 4, clip = true,
        fill = selected and "secondary_container" or "surface",
        onClick = function() chooseWindow(window) end, tooltip = title(window) }, {
        label(title(window), 13, { maxWidth = wide and 340 or 160, maxLines = 1,
          color = selected and "on_secondary_container" or "on_surface" }),
      }),
      label(loc, 11, { color = "on_surface_variant", maxLines = 1 }),
    }))
  end
  return result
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

local function destinationButtons(workspace, window)
  local items = {}
  for _, target in ipairs(state.view.workspaces) do
    if target.key ~= workspace.key and not target.special then
      local loc = target.monitor and (" · " .. target.monitor.name) or ""
      table.insert(items, ui.button({ text = workspaceName(target) .. loc, controlSize = "sm",
        variant = "ghost", contentAlign = "start",
        onClick = function() act("move", window, target) end }))
    end
  end
  if #items == 0 then items[1] = label(tr("open_another_workspace"), 13, { color = "on_surface_variant" }) end
  return items
end

local function details(workspace, wide, mapWidth, mapHeight)
  local window = selectedWindow(workspace)
  local count = #workspace.windows
  local status = workspace.active and tr("on_screen") or tr("in_background")
  local subtitle = status .. "  ·  " .. (count == 1 and tr("one_window") or tostring(count) .. " " .. tr("windows"))
  local map, fallback = canvas(workspace, mapWidth, mapHeight)
  local content = {
    ui.row({ gap = 8, align = "center" }, {
      label(workspaceName(workspace), 21, { flexGrow = 1, fontWeight = "bold", maxLines = 1 }),
      ui.button({ key = "open-workspace", text = tr("go_to_workspace"), enabled = not workspace.special,
        controlSize = "sm", variant = "outline", onClick = function() act("workspace", nil, workspace) end }),
    }),
    label(subtitle, 12, { color = "on_surface_variant" }),
  }
  if map then table.insert(content, ui.column({ align = "center", minHeight = 1 }, { map })) end
  if not map or fallback then
    table.insert(content, label(tr("positions_unavailable"), 12,
      { color = "on_surface_variant", maxLines = 2 }))
  end
  if window then
    if state.moving then
      table.insert(content, label(tr("move_to_workspace"), 14, { fontWeight = "bold" }))
      for _, row in ipairs(destinationButtons(workspace, window)) do table.insert(content, row) end
    end
    local buttons = {
      ui.button({ text = tr("close_window"), variant = "ghost", controlSize = "sm",
        onClick = function() act("close", window) end }),
      ui.button({ text = state.moving and tr("cancel_move") or tr("move"), variant = "ghost", controlSize = "sm",
        onClick = function() state.moving = not state.moving; render() end }),
      ui.button({ key = "focus-window", text = tr("open_window"), variant = "primary", controlSize = "sm",
        onClick = function() act("focus", window) end }),
    }
    if not workspace.special and window.fullscreen == 0 then
      table.insert(buttons, 2, ui.button({ key = "minimize-window", text = tr("minimize"), variant = "ghost",
        controlSize = "sm", onClick = function() act("minimize", window, workspace) end }))
    end
    if window.fullscreen == 0 or window.fullscreen == 1 then
      local maximized = window.fullscreen == 1
      table.insert(buttons, 2, ui.button({ key = "maximize-window", variant = "ghost", controlSize = "sm",
        text = noctalia.tr(maximized and "overview.restore_window" or "overview.maximize_window"),
        onClick = function() act(maximized and "restore" or "maximize", window) end }))
    end
    table.insert(content, ui.row({ gap = 6, align = "center", justify = "end" }, buttons))
  elseif count > 0 then
    table.insert(content, label(tr("select_window"), 12, { color = "on_surface_variant" }))
  end
  for _, row in ipairs(windowList(workspace, wide)) do table.insert(content, row) end
  return content
end

function render()
  -- Follow live focus in the map, but keep the dimensions of the output
  -- that opened this panel. Moving focus to another display must not move
  -- the action row underneath the pointer.
  local host = state.view and state.view.monitors[state.viewportMonitor]
  local bounds = model.monitorBounds(host)
  local width = math.min(920, (bounds and bounds.w or 900) - 30)
  local height = bounds and bounds.h or 768
  local wide = width >= 660
  local workspace = current()
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      label(tr("title"), 24, { fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "refresh", variant = "ghost", controlSize = "sm", tooltip = tr("refresh"),
        onClick = refreshOverview }),
      ui.button({ glyph = "close", variant = "ghost", controlSize = "sm", tooltip = tr("close"),
        onClick = function() panel.close() end }),
    }),
  }
  local err = state.fetchError or state.error
  if err then table.insert(children, label(err, 13, { color = "error", maxLines = 2 })) end
  if workspace then
    local mapWidth = math.max(180, width - (wide and 272 or 68))
    local mapHeight = math.max(130, math.min(266, height * 0.29))
    if wide then
      table.insert(children, ui.row({ gap = 20, align = "stretch", flexGrow = 1 }, {
        ui.scroll({ key = "workspaces", width = 186, gap = 5, align = "stretch", revealKey = "workspace:" .. workspace.key },
          rail(186)),
        ui.scroll({ key = "overview", gap = 8, flexGrow = 1, align = "stretch", revealKey = state.window and "list:" .. state.window or "open-workspace" },
          details(workspace, wide, mapWidth, mapHeight)),
      }))
    else
      local compact = rail(math.max(180, width - 58))
      table.insert(compact, ui.separator({ color = "outline_variant" }))
      for _, child in ipairs(details(workspace, wide, mapWidth, mapHeight)) do table.insert(compact, child) end
      table.insert(children, ui.scroll({ key = "overview", gap = 8, flexGrow = 1, align = "stretch" }, compact))
    end
    local prompt = tr("keyboard_hint")
    table.insert(children, label(prompt, 11, { color = "on_surface_variant", maxLines = 2 }))
  elseif not err and (not state.view or #(state.view.minimized or {}) == 0) then
    table.insert(children, label(state.pending and tr("loading") or tr("none_available"), 14))
  else
    table.insert(children, ui.button({ text = tr("try_again"), onClick = refreshOverview, controlSize = "sm", variant = "outline" }))
  end
  local minimized = minimizedSection()
  if minimized then table.insert(children, 2, minimized) end
  panel.render(ui.column({ gap = 12, padding = 16, align = "stretch", flexGrow = 1 }, children))
end

function onKey(chord, pressed)
  if not pressed or not state.view then return end
  local workspace = current()
  if not workspace then return end
  if chord == "up" or chord == "down" then
    local workspaces = state.view.workspaces
    for i, item in ipairs(workspaces) do
      if item == workspace then
        choose(workspaces[math.max(1, math.min(#workspaces, i + (chord == "up" and -1 or 1)))])
        return
      end
    end
  elseif chord == "left" or chord == "right" then
    if #workspace.windows == 0 then return end
    local index = chord == "right" and 0 or #workspace.windows + 1
    for i, window in ipairs(workspace.windows) do
      if state.window == model.token(window) then index = i; break end
    end
    chooseWindow(workspace.windows[math.max(1, math.min(#workspace.windows, index + (chord == "right" and 1 or -1)))])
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
