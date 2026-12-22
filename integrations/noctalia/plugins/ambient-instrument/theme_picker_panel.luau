-- After Hours STUDIO for Noctalia 5.6.
--
-- STUDIO is a composition layer, not a second Settings application. It keeps
-- three decisions independent: palette, wallpaper and visual arrangement.
-- Palette and wallpaper use Noctalia's persisted appearance actions. Layout
-- uses the native config-set path for a small allowlisted set of bar and dock
-- fields and the switcher preference. Favorites and widget placement remain
-- owned by native Settings.

local root = noctalia.getConfig("asset_root") or ""
local function tr(key) return noctalia.tr("studio." .. key) end

local activeMode = noctalia.getSetting("theme.mode") or ""
local activePalette = noctalia.getSetting("theme.custom_palette") or ""
local activeSource = noctalia.getSetting("theme.source") or "custom"
local applying = false
local statusText = ""
local lastRollback, interrupted = nil, nil
local journalDirectory = noctalia.pluginDataDir()
local journalPath = journalDirectory and journalDirectory .. "/studio-transaction.json" or nil

local palettes = {
  {
    id = "viaduct", label = "Viaduct", name = "Viaduct",
    mode = "dark",
  },
  {
    id = "observatory", label = "Observatory", name = "Observatory",
    mode = "dark",
  },
  {
    id = "paper", label = "Paper", name = "Paper",
    mode = "light",
  },
  {
    id = "atelier", label = "Atelier", name = "Atelier",
    mode = "dark",
  },
  {
    id = "tidal", label = "Tidal", name = "Tidal",
    mode = "dark",
  },
  {
    id = "dusk", label = tr("dusk"), name = "Dusk",
    mode = "dark",
  },
}

local wallpapers = {
  {
    id = "viaduct", label = "Viaduct", left = "viaduct.jpg",
    right = "viaduct.jpg", single = "viaduct.jpg",
  },
  {
    id = "observatory", label = "Observatory", left = "observatory-left.jpg",
    right = "observatory-right.jpg", single = "observatory-single.jpg",
  },
  {
    id = "paper", label = "Paper", left = "paper-left.svg",
    right = "paper-right.svg", single = "paper-left.svg",
  },
  {
    id = "atelier", label = "Atelier", left = "atelier-left.svg",
    right = "atelier-right.svg", single = "atelier-left.svg",
  },
  {
    id = "tidal", label = "Tidal", left = "tidal-left.svg",
    right = "tidal-right.svg", single = "tidal-left.svg",
  },
  {
    id = "dusk", label = tr("dusk"), left = "dusk.png",
    right = "dusk.png", single = "dusk.png",
  },
}

-- These are visual arrangements, not complete profiles. Each one writes only
-- the bar geometry and dock geometry listed below. Native Settings owns all
-- other configuration, including favorites, widgets and personal modules.
local layouts = {
  {
    id = "quiet_top", label = tr("layout_compact_top"),
    bar = {
      position = "top", thickness = 38, margin_edge = 0, margin_ends = 0, padding = 8,
      widget_spacing = 12, background_opacity = 0.96, radius = 0, shadow = false,
      compositor_blur = false,
    },
    dock = {
      position = "bottom", icon_size = 64, main_axis_padding = 16, cross_axis_padding = 10,
      item_spacing = 10, margin_edge = 18, radius = 24,
      magnification = true, magnification_scale = 1.20,
    },
  },
  {
    id = "side_rail", label = tr("layout_left_dock"),
    bar = {
      position = "top", thickness = 44, margin_edge = 10, margin_ends = 28, padding = 12,
      widget_spacing = 10, background_opacity = 0.82, radius = 16, shadow = true,
      compositor_blur = true,
    },
    dock = {
      position = "left", icon_size = 56, main_axis_padding = 18, cross_axis_padding = 12,
      item_spacing = 10, margin_edge = 16, radius = 20,
      magnification = false, magnification_scale = 1.08,
    },
  },
  {
    id = "low_desk", label = tr("layout_bottom_bar"),
    bar = {
      position = "bottom", thickness = 42, margin_edge = 12, margin_ends = 18, padding = 12,
      widget_spacing = 10, background_opacity = 0.86, radius = 18, shadow = true,
      compositor_blur = false,
    },
    dock = {
      position = "right", icon_size = 52, main_axis_padding = 14, cross_axis_padding = 9,
      item_spacing = 8, margin_edge = 10, radius = 12,
      magnification = false, magnification_scale = 1.12,
    },
  },
}

local selectedPalette = ""
local selectedWallpaper = ""
local selectedLayout = ""
local selectedDockSize, selectedDockEdge, selectedDockHide = nil, nil, nil
local dockEdges = { "bottom", "left", "right", "top" }
local dockHideModes = { "off", "on", "smart" }
local selectedOverviewLayout = ""
local overviewSettingPath = 'plugin_settings."after-hours/ambient-instrument".overview_layout'
local overviewLayoutValues = { quick_switcher = true, desktop_strip = true,
  lanes = true, focus_strip = true, storyboard = true }

local function appliedOverviewLayout()
  local value = noctalia.getConfig("overview_layout") or "quick_switcher"
  return overviewLayoutValues[value] and value or "quick_switcher"
end

local function asset(name)
  if root == "" then return "" end
  return noctalia.expandPath(root .. "/" .. name)
end

local function validAsset(path)
  return path ~= "" and path ~= nil and noctalia.fileExists(path)
end

local function tomlString(value)
  local text = tostring(value):gsub("\\", "\\\\"):gsub('"', '\\"')
  return '"' .. text .. '"'
end

local function tomlValue(value)
  if type(value) == "string" then return tomlString(value) end
  if type(value) == "boolean" then return value and "true" or "false" end
  if type(value) == "number" then return tostring(value) end
  return nil
end

local function run(args, done)
  if not noctalia.runAsync(args, function(result)
    local stdout = result.stdout or ""
    local stderr = result.stderr or ""
    if result.exitCode ~= 0 or stdout:sub(1, 6) == "error:" or stderr:sub(1, 6) == "error:" then
      done(false, stderr ~= "" and stderr or (stdout ~= "" and stdout or tr("rejected")))
      return
    end
    done(true, stdout)
  end) then done(false, tr("could_not_start")) end
end

local function openSettings()
  local helper = noctalia.getenv("AFTER_HOURS_SETTINGS_OPEN")
  local args = helper and helper ~= "" and { helper } or { "noctalia", "msg", "settings-open" }
  run(args, function(ok, detail)
    if not ok then statusText = detail; render() end
  end)
end

local function outputList()
  local outputs = noctalia.outputs() or {}
  table.sort(outputs, function(a, b)
    if a.x ~= b.x then return a.x < b.x end
    if a.y ~= b.y then return (a.y or 0) < (b.y or 0) end
    return a.name < b.name
  end)
  return outputs
end

local function findById(items, id)
  for _, item in ipairs(items) do
    if item.id == id then return item end
  end
  return items[1]
end

local function paletteId(value)
  if value == nil then return nil end
  local candidate = string.lower(tostring(value))
  for _, palette in ipairs(palettes) do
    if candidate == palette.id or candidate == string.lower(palette.name) then
      return palette.id
    end
  end
  return nil
end

local function safeBarName()
  local candidate = noctalia.getSetting("bar.order[0]")
  if type(candidate) == "string" and candidate:match("^[%w_-]+$") then return candidate end
  return nil
end

local layoutFields = {
  "position", "thickness", "margin_edge", "margin_ends", "padding", "widget_spacing",
  "background_opacity", "radius", "shadow", "compositor_blur",
}
local dockFields = {
  "position", "icon_size", "main_axis_padding", "cross_axis_padding", "item_spacing",
  "margin_edge", "radius", "magnification", "magnification_scale",
}

local function snapshotLayout()
  local activeBarName = safeBarName()
  local state = { barName = activeBarName, bar = {}, dock = {} }
  if not activeBarName then return state end
  for _, field in ipairs(layoutFields) do
    state.bar[field] = noctalia.getSetting("bar." .. activeBarName .. "." .. field)
  end
  for _, field in ipairs(dockFields) do
    state.dock[field] = noctalia.getSetting("dock." .. field)
  end
  return state
end

local function sameValue(a, b)
  if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.00001 end
  return a == b
end

local function hasField(fields, field)
  for _, name in ipairs(fields) do if name == field then return true end end
  return false
end

local function validOperation(op)
  if type(op) ~= "table" or type(op.before) ~= type(op.after) then return false end
  if op.kind == "config" and type(op.key) == "string" then
    if op.key == overviewSettingPath then
      return overviewLayoutValues[op.before] == true and overviewLayoutValues[op.after] == true
    end
    local field = op.key:match("^dock%.([%w_]+)$")
    if op.key == "dock.auto_hide" or op.key == "dock.smart_auto_hide" then
      return type(op.before) == "boolean"
    end
    if op.key == "dock.position" then
      return table.find(dockEdges, op.before) ~= nil and table.find(dockEdges, op.after) ~= nil
    end
    if not field or not hasField(dockFields, field) then
      field = op.key:match("^bar%.[%w_-]+%.([%w_]+)$")
      if not field or not hasField(layoutFields, field) then return false end
    end
    return tomlValue(op.before) ~= nil and tomlValue(op.after) ~= nil
  elseif op.kind == "wallpaper" and type(op.key) == "string" and op.key:match("^[%w_%-%.]+$") then
    return type(op.before) == "string" and op.before:sub(1,1) == "/" and op.after:sub(1,1) == "/"
  elseif op.kind == "mode" then
    local modes = { light = true, dark = true, auto = true, system = true }
    return modes[op.before] == true and modes[op.after] == true
  elseif op.kind == "palette" then
    return type(op.before) == "string" and #op.before <= 200 and type(op.after) == "string" and #op.after <= 200
  end
  return false
end

local function operation(kind, key, before, after)
  local op = { kind = kind, key = key, before = before, after = after }
  return validOperation(op) and op or nil
end

local function valueOf(op)
  if op.kind == "config" then
    if op.key == overviewSettingPath then return noctalia.getConfig("overview_layout") end
    return noctalia.getSetting(op.key)
  end
  if op.kind == "wallpaper" then return noctalia.wallpaperPath(op.key) end
  if op.kind == "mode" then return noctalia.getSetting("theme.mode") end
  if noctalia.getSetting("theme.source") == "custom" then return noctalia.getSetting("theme.custom_palette") end
  return nil
end

local function journalApplied(record)
  if type(record) ~= "table" or record.phase ~= "applying"
      or record.count ~= #record.steps or record.count < 1 then return false end
  for _, op in ipairs(record.steps) do
    if not sameValue(valueOf(op), op.after) then return false end
  end
  return true
end

local function journalRestored(record)
  if type(record) ~= "table" or record.phase ~= "undoing"
      or record.count ~= #record.steps or record.count < 1 then return false end
  for _, op in ipairs(record.steps) do
    if not sameValue(valueOf(op), op.before) then return false end
  end
  return true
end

local function invoke(op, value, done)
  if op.kind == "wallpaper" and not validAsset(value) then done(false, tr("wallpaper_unavailable")); return end
  local argv = { "noctalia", "msg" }
  if op.kind == "config" then
    table.insert(argv, "config-set")
    table.insert(argv, op.key)
    table.insert(argv, tomlValue(value))
  elseif op.kind == "wallpaper" then
    table.insert(argv, "wallpaper-set")
    table.insert(argv, op.key)
    table.insert(argv, value)
  elseif op.kind == "mode" then
    table.insert(argv, "theme-mode-set")
    table.insert(argv, value)
  else
    table.insert(argv, "color-scheme-set")
    table.insert(argv, "custom")
    table.insert(argv, value)
  end
  run(argv, done)
end

local function saveJournal(phase, steps, count, done)
  -- Persist intent before dispatch. Replace the small journal by rename so
  -- interruption leaves a complete old or new record.
  if journalPath == nil then done(false); return end
  local payload = noctalia.json.encode({ version = 1, phase = phase, steps = steps, count = count })
  local pending = journalPath .. ".new"
  if not payload or not noctalia.writeFile(pending, payload) then done(false); return end
  run({ "mv", "-f", "--", pending, journalPath }, done)
end

local function loadJournal()
  if journalPath == nil then return nil end
  local data = noctalia.readFile(journalPath)
  if not data then return nil end
  local record = noctalia.json.decode(data)
  if type(record) ~= "table" or record.version ~= 1 then return nil end
  if record.phase ~= "applying" and record.phase ~= "undoing" and record.phase ~= "applied" then return nil end
  if type(record.steps) ~= "table" or #record.steps > 80 or type(record.count) ~= "number"
      or record.count < 0 or record.count > #record.steps or record.count % 1 ~= 0 then return nil end
  for _, op in ipairs(record.steps) do if not validOperation(op) then return nil end end
  return record
end

local function applyOperations(steps, index, done)
  if index > #steps then done(true); return end
  local op = steps[index]
  if not sameValue(valueOf(op), op.before) then
    done(false, tr("setting_changed"), index - 1)
    return
  end
  saveJournal("applying", steps, index, function(saved)
    if not saved then done(false, tr("recovery_record"), index - 1); return end
    invoke(op, op.after, function(ok, detail)
      if not ok then done(false, detail, index); return end
      applyOperations(steps, index + 1, done)
    end)
  end)
end

local function restoreSnapshot(steps, done, count)
  local function restore(index, allRestored)
    if index == 0 then done(allRestored); return end
    local op = steps[index]
    local current = valueOf(op)
    if sameValue(current, op.before) then
      restore(index - 1, allRestored)
    elseif sameValue(current, op.after) then
      invoke(op, op.before, function(ok) restore(index - 1, ok and allRestored) end)
    else
      -- A later edit is authoritative, including a removed output.
      restore(index - 1, false)
    end
  end
  restore(count or #steps, true)
end

local function finishRestore(restored)
  applying = false
  if restored then
    lastRollback, interrupted = nil, nil
    statusText = tr("restore_ok")
  else
    statusText = tr("restore_partial")
    interrupted = loadJournal()
  end
  render()
end

local function restoreAndSave(steps, count)
  restoreSnapshot(steps, function(restored)
    if not restored then finishRestore(false); return end
    saveJournal("applied", {}, 0, finishRestore)
  end, count)
end

local function failAndRollback(steps, detail, count)
  statusText = detail or tr("restore_in_progress")
  render()
  restoreAndSave(steps, count)
end

local function wallpaperOperations(wallpaper)
  local outputs = outputList()
  local operations = {}
  for index, output in ipairs(outputs) do
    local filename = #outputs == 1 and wallpaper.single or (index == 1 and wallpaper.left or wallpaper.right)
    local path = asset(filename)
    if not validAsset(path) then return nil, tr("wallpaper_unavailable") end
    local prior = noctalia.wallpaperPath(output.name)
    if not validAsset(prior) then return nil, tr("set_wallpaper") end
    if path ~= prior then
      local op = operation("wallpaper", output.name, prior, path)
      if not op then return nil, tr("display_path_unavailable") end
      table.insert(operations, op)
    end
  end
  if #outputs == 0 then return nil, tr("no_display") end
  return operations
end

local function layoutOperations(layout)
  local prior = snapshotLayout()
  if not prior.barName then return nil end
  local operations = {}
  for _, field in ipairs(layoutFields) do
    local op = operation("config", "bar." .. prior.barName .. "." .. field, prior.bar[field], layout.bar[field])
    if not op then return nil end
    if not sameValue(layout.bar[field], prior.bar[field]) then table.insert(operations, op) end
  end
  for _, field in ipairs(dockFields) do
    local op = operation("config", "dock." .. field, prior.dock[field], layout.dock[field])
    if not op then return nil end
    if not sameValue(layout.dock[field], prior.dock[field]) then table.insert(operations, op) end
  end
  return operations
end

local function beginApply(operations)
  if applying or interrupted then return end
  if operations == nil or #operations == 0 then
    statusText = tr("nothing_to_apply")
    render()
    return
  end
  applying = true
  statusText = tr("applying")
  render()
  applyOperations(operations, 1, function(ok, detail, count)
    if not ok then
      failAndRollback(operations, detail, count)
      return
    end
    saveJournal("applied", operations, #operations, function(saved)
      if not saved then
        failAndRollback(operations, tr("recovery_record"), #operations)
        return
      end
      lastRollback = operations
      applying = false
      selectedPalette, selectedWallpaper, selectedLayout, selectedDockSize = "", "", "", nil
      selectedDockEdge, selectedDockHide = nil, nil
      selectedOverviewLayout = ""
      statusText = tr("applied_ok")
      render()
    end)
  end)
end

local function applySelected()
  if applying or interrupted then return end
  activeMode = noctalia.getSetting("theme.mode") or ""
  activeSource = noctalia.getSetting("theme.source") or ""
  activePalette = noctalia.getSetting("theme.custom_palette") or ""
  local operations = {}
  if selectedPalette ~= "" then
    local palette = findById(palettes, selectedPalette)
    local prior = { mode = activeMode, source = activeSource, palette = activePalette }
    if prior.mode == "" or prior.source ~= "custom" or prior.palette == "" then
      statusText = tr("select_custom")
      render()
      return
    end
    if palette.mode ~= prior.mode then
      local op = operation("mode", "theme.mode", prior.mode, palette.mode)
      if not op then statusText = tr("supported_mode"); render(); return end
      table.insert(operations, op)
    end
    if palette.name ~= prior.palette then
      local op = operation("palette", "theme.custom_palette", prior.palette, palette.name)
      if not op then statusText = tr("palette_unreadable"); render(); return end
      table.insert(operations, op)
    end
  end
  if selectedWallpaper ~= "" then
    local wallpaper = findById(wallpapers, selectedWallpaper)
    local wallpaperOps, errorText = wallpaperOperations(wallpaper)
    if wallpaperOps == nil then
      statusText = errorText
      render()
      return
    end
    for _, op in ipairs(wallpaperOps) do table.insert(operations, op) end
  end
  if selectedLayout ~= "" then
    local layout = findById(layouts, selectedLayout)
    local changes = layoutOperations(layout)
    if not changes then
      statusText = tr("layout_unreadable")
      render()
      return
    end
    for _, op in ipairs(changes) do table.insert(operations, op) end
  end
  if selectedDockSize ~= nil then
    local prior = tonumber(noctalia.getSetting("dock.icon_size"))
    if not prior or selectedDockSize < 32 or selectedDockSize > 96 then
      statusText = tr("layout_unreadable")
      render()
      return
    end
    if selectedLayout ~= "" then
      for index = #operations, 1, -1 do
        if operations[index].key == "dock.icon_size" then table.remove(operations, index) end
      end
    end
    local op = operation("config", "dock.icon_size", prior, selectedDockSize)
    if not op then statusText = tr("layout_unreadable"); render(); return end
    if not sameValue(prior, selectedDockSize) then table.insert(operations, op) end
  end
  local function appendDock(key, value)
    if value == nil then return true end
    local op = operation("config", key, noctalia.getSetting(key), value)
    if not op then return false end
    for index = #operations, 1, -1 do
      if operations[index].key == key then table.remove(operations, index) end
    end
    if not sameValue(op.before, op.after) then table.insert(operations, op) end
    return true
  end
  if not appendDock("dock.position", selectedDockEdge)
    or (selectedDockHide and (not appendDock("dock.auto_hide", selectedDockHide == "on")
      or not appendDock("dock.smart_auto_hide", selectedDockHide == "smart"))) then
    statusText = tr("layout_unreadable")
    render()
    return
  end
  if selectedOverviewLayout ~= "" then
    local prior = appliedOverviewLayout()
    local op = operation("config", overviewSettingPath, prior, selectedOverviewLayout)
    if not op then statusText = tr("overview_layout_unreadable"); render(); return end
    if not sameValue(prior, selectedOverviewLayout) then table.insert(operations, op) end
  end
  beginApply(operations)
end

local function refreshState()
  activeMode = noctalia.getSetting("theme.mode") or activeMode
  activePalette = noctalia.getSetting("theme.custom_palette") or activePalette
  activeSource = noctalia.getSetting("theme.source") or activeSource
  -- Native Noctalia stores the human-readable palette name, while STUDIO
  -- uses stable lowercase ids for cards and operations.
end

local section = "appearance"
local sections = { "appearance", "bar_dock", "widgets", "behavior", "system" }

local function appliedPalette()
  if activeSource ~= "custom" then return nil end
  local id = paletteId(activePalette)
  for _, item in ipairs(palettes) do
    if item.id == id and item.mode == activeMode then return id end
  end
  return nil
end

local function appliedWallpaper()
  local outputs = outputList()
  if #outputs == 0 then return nil end
  for _, item in ipairs(wallpapers) do
    local matches = true
    for index, output in ipairs(outputs) do
      local name = #outputs == 1 and item.single or (index == 1 and item.left or item.right)
      if noctalia.wallpaperPath(output.name) ~= asset(name) then matches = false end
    end
    if matches then return item.id end
  end
  return nil
end

local function appliedLayout()
  local current = snapshotLayout()
  for _, item in ipairs(layouts) do
    local matches = true
    for _, field in ipairs(layoutFields) do
      if not sameValue(current.bar[field], item.bar[field]) then matches = false end
    end
    for _, field in ipairs(dockFields) do
      if not sameValue(current.dock[field], item.dock[field]) then matches = false end
    end
    if matches then return item.id end
  end
  return nil
end

local function resetDraft()
  selectedPalette, selectedWallpaper, selectedLayout = "", "", ""
  selectedDockSize, selectedDockEdge, selectedDockHide = nil, nil, nil
  selectedOverviewLayout = ""
end

function undoLast()
  if applying then return end
  if interrupted then
    applying = true
    restoreAndSave(interrupted.steps, interrupted.count)
    return
  end
  if not lastRollback then return end
  for _, op in ipairs(lastRollback) do
    if not sameValue(valueOf(op), op.after) then
      statusText = tr("undo_skipped")
      render()
      return
    end
  end
  applying = true
  statusText = tr("restore_in_progress")
  render()
  saveJournal("undoing", lastRollback, #lastRollback, function(saved)
    if saved then
      resetDraft()
      restoreAndSave(lastRollback, #lastRollback)
    else
      applying = false
      statusText = tr("recovery_record")
      render()
    end
  end)
end

local function keepChanges()
  if not interrupted or applying then return end
  applying = true
  saveJournal("applied", {}, 0, function(saved)
    applying = false
    if saved then
      interrupted, lastRollback = nil, nil
      statusText = ""
    else
      statusText = tr("recovery_record")
    end
    render()
  end)
end

local function label(text, size, color, width)
  return ui.label({
    text = text, fontSize = size, color = color or "on_surface",
    maxWidth = width, maxLines = 2,
  })
end

local function button(text, action, enabled, variant)
  return ui.button({
    text = text, onClick = action, enabled = enabled,
    variant = variant or "ghost", controlSize = "md",
  })
end

local widgetSummaryNames = {
  clock = "widget_clock",
  calendar = "widget_calendar",
  volume = "widget_volume",
  media = "widget_media",
  media_player = "widget_media",
  sysmon = "widget_system_monitor",
  weather = "widget_weather",
  ["after-hours/ambient-instrument:scene"] = "widget_ambient_instrument",
  ["after-hours/system-atlas:atlas"] = "widget_system_atlas",
  ["after-hours/system-atlas:cpu"] = "widget_system_atlas",
  ["after-hours/system-atlas:memory"] = "widget_system_atlas",
  ["after-hours/system-atlas:gpu"] = "widget_system_atlas",
  ["after-hours/system-atlas:storage"] = "widget_system_atlas",
  ["after-hours/system-atlas:network"] = "widget_system_atlas",
  ["after-hours/window-tools:minimized"] = "widget_minimized_windows",
}

local function configuredWidgetsSummary()
  local order = noctalia.getSetting("desktop_widgets.widget_order")
  local widgets = noctalia.getSetting("desktop_widgets.widget")
  if type(order) ~= "table" or type(widgets) ~= "table" then
    return tr("widget_state_unavailable")
  end

  local names, seen = {}, {}
  local configured, visible = 0, 0
  local function addWidget(id)
    local widget = widgets[id]
    if type(id) ~= "string" or type(widget) ~= "table" or seen[id] then return end
    seen[id] = true
    configured = configured + 1
    if widget.enabled ~= false then visible = visible + 1 end
    local key = type(widget.type) == "string" and widgetSummaryNames[widget.type] or nil
    local name = tr(key or "widget_other")
    if widget.enabled == false then name = name .. " · " .. tr("widget_hidden") end
    table.insert(names, name)
  end

  for _, id in ipairs(order) do addWidget(id) end
  local remaining = {}
  for id, widget in pairs(widgets) do
    if type(id) == "string" and type(widget) == "table" and not seen[id] then
      table.insert(remaining, id)
    end
  end
  table.sort(remaining)
  for _, id in ipairs(remaining) do addWidget(id) end

  if configured == 0 then return tr("widgets_none") end
  local count = tostring(configured) .. " " .. tr(configured == 1 and "widget_placed" or "widgets_placed")
  if visible ~= configured then
    count = count .. " · " .. tostring(visible) .. " " .. tr("widgets_visible")
  end
  return count, table.concat(names, " · ")
end

local function diagram(layout)
  local left = layout.dock.position == "left"
  local right = layout.dock.position == "right"
  local vertical = left or right
  local top = layout.bar.position == "top"
  local bar = ui.box({ width = 90, height = 3, radius = 1, fill = "on_surface_variant" })
  local dock = ui.box({ width = vertical and 4 or 34, height = vertical and 15 or 3,
    radius = 1, fill = "primary" })
  local middle = ui.row({ gap = 4, height = 17, align = "center", justify = "space_between" }, {
    left and dock or ui.box({ width = 4, height = 1 }),
    ui.box({ width = 66, height = 15, radius = 2, fill = "outline_variant/0.55" }),
    right and dock or ui.box({ width = 4, height = 1 }),
  })
  local children = {}
  if top then table.insert(children, bar) end
  if layout.dock.position == "top" then table.insert(children, dock) end
  table.insert(children, middle)
  if layout.dock.position == "bottom" then table.insert(children, dock) end
  if not top then table.insert(children, bar) end
  return ui.column({ width = 108, height = 42, padding = 4, gap = 2, align = "center",
    justify = "center", fill = "surface_container_high", radius = 6 }, children)
end

local function isPending()
  return selectedPalette ~= "" or selectedWallpaper ~= "" or selectedLayout ~= ""
    or selectedDockSize ~= nil or selectedDockEdge ~= nil or selectedDockHide ~= nil or selectedOverviewLayout ~= ""
end

local function settingRow(title, note, control)
  return ui.column({ gap = 5, paddingV = 4, align = "stretch" }, {
    ui.row({ gap = 16, align = "center" }, {
      ui.column({ gap = 3, flexGrow = 1, align = "stretch" }, {
        ui.label({ text = title, fontWeight = "medium", fontSize = 14 }),
        label(note, 12, "on_surface_variant"),
      }),
      control,
    }),
    ui.separator({ color = "outline_variant/0.55" }),
  })
end

local function choiceControl(key, items, current, picked, select)
  local options = { tr("custom") }
  local index = 0
  for i, item in ipairs(items) do
    options[i + 1] = item.label
    if item.id == (picked ~= "" and picked or current) then index = i end
  end
  return ui.select({ key = key, options = options, selectedIndex = index, width = 196,
    controlSize = "sm", enabled = not applying, onChange = function(position)
      local item = items[tonumber(position)]
      select(item and item.id ~= current and item.id or "")
      statusText = ""
      render()
    end })
end

local function dockSelect(key, values, active, select)
  local options = {}
  for i, value in ipairs(values) do options[i] = tr(key .. "_" .. value) end
  return ui.select({ key = "studio-dock-" .. key, options = options, width = 196,
    selectedIndex = (table.find(values, active) or 1) - 1, controlSize = "sm",
    enabled = not applying, onChange = function(position)
      local value = values[tonumber(position) + 1]
      if value then select(value); statusText = ""; render() end
    end })
end

local function editWidgets()
  run({ "noctalia", "msg", "desktop-widgets-toggle-edit" }, function(ok, detail)
    if ok then panel.close() else statusText = detail; render() end
  end)
end

function render()
  local pending = isPending()
  local rows = {}
  local headingPreview
  local function add(title, note, control)
    table.insert(rows, settingRow(tr(title), tr(note), control))
  end
  if section == "appearance" then
    add("colors", "palette_note", choiceControl("studio-palette", palettes, appliedPalette(),
      selectedPalette, function(value) selectedPalette = value end))
    add("wallpaper", "wallpaper_note", choiceControl("studio-wallpaper", wallpapers, appliedWallpaper(),
      selectedWallpaper, function(value) selectedWallpaper = value end))
    local outputs = outputList()
    local path = #outputs > 0 and noctalia.wallpaperPath(outputs[1].name) or ""
    if selectedWallpaper ~= "" then path = asset(findById(wallpapers, selectedWallpaper).single) end
    if validAsset(path) then
      table.insert(rows, ui.image({ path = path, width = 420, height = 118, radius = 8, fit = "cover" }))
    end
  elseif section == "bar_dock" then
    add("layout_preset", "layout_note", choiceControl("studio-layout", layouts, appliedLayout(),
      selectedLayout, function(value) selectedLayout = value end))
    local current = snapshotLayout()
    local preset = selectedLayout ~= "" and findById(layouts, selectedLayout) or nil
    local effectiveSize = selectedDockSize or (preset and preset.dock.icon_size) or current.dock.icon_size
    if type(effectiveSize) == "number" then
      local function changeSize(step)
        local value = math.clamp(effectiveSize + step, 32, 96)
        local base = preset and preset.dock.icon_size or current.dock.icon_size
        selectedDockSize = value ~= base and value or nil
        statusText = ""
        render()
      end
      add("dock_size", "size_note", ui.row({ gap = 8, align = "center" }, {
        ui.button({ text = "−", tooltip = tr("dock_size_down"), controlSize = "sm", variant = "outline",
          enabled = not applying and effectiveSize > 32, onClick = function() changeSize(-4) end }),
        ui.label({ text = tostring(effectiveSize) .. " px", width = 60, textAlign = "center" }),
        ui.button({ text = "+", tooltip = tr("dock_size_up"), controlSize = "sm", variant = "outline",
          enabled = not applying and effectiveSize < 96, onClick = function() changeSize(4) end }),
      }))
    end
    local base = preset or current
    local edge = selectedDockEdge or base.dock.position
    if edge then
      add("dock_edge", "dock_edge_note", dockSelect("edge", dockEdges, edge, function(value)
        selectedDockEdge = value ~= base.dock.position and value or nil
      end))
    end
    local auto = noctalia.getSetting("dock.auto_hide")
    local smart = noctalia.getSetting("dock.smart_auto_hide")
    local hideMode = smart == true and "smart" or (auto == true and "on" or "off")
    if type(auto) == "boolean" and type(smart) == "boolean" then
      add("dock_hide", "dock_hide_note", dockSelect("hide", dockHideModes,
        selectedDockHide or hideMode, function(value)
          selectedDockHide = value ~= hideMode and value or nil
        end))
    end
    local preview = { bar = base.bar, dock = { position = edge } }
    if preview.bar.position and preview.dock.position then
      headingPreview = diagram(preview)
    end
  elseif section == "widgets" then
    add("widget_editor", "widget_note", button(tr("edit_widgets"), editWidgets, not applying, "outline"))
    add("compositions", "compositions_note", button(tr("open"), function()
      noctalia.togglePanel("after-hours/ambient-instrument:desktop_compositions")
    end, not applying, "outline"))
    local count, names = configuredWidgetsSummary()
    local summaryRows = {
      ui.row({ gap = 8, align = "center" }, {
        ui.label({ text = tr("widgets_summary"), fontSize = 13, fontWeight = "medium", flexGrow = 1 }),
        ui.label({ text = count, fontSize = 12, color = "on_surface_variant" }),
      }),
    }
    if names and names ~= "" then
      table.insert(summaryRows, label(names, 12, "on_surface_variant"))
    end
    table.insert(rows, ui.column({ gap = 5, padding = 10, align = "stretch",
      fill = "surface_container_low", radius = 7 }, summaryRows))
  elseif section == "behavior" then
    local value = selectedOverviewLayout ~= "" and selectedOverviewLayout or appliedOverviewLayout()
    add("overview_layout_short", "switcher_note", ui.select({
      key = "studio-overview-layout", width = 196,
      options = { tr("overview_layout_quick"), tr("overview_layout_desktops") },
      selectedIndex = value == "quick_switcher" and 0 or 1,
      controlSize = "sm", enabled = not applying,
      onChange = function(position)
        local nextValue = ({ "quick_switcher", "desktop_strip" })[tonumber(position) + 1]
        if nextValue then
          selectedOverviewLayout = nextValue ~= appliedOverviewLayout() and nextValue or ""
          statusText = ""
          render()
        end
      end,
    }))
  else
    add("settings", "settings_note", button(tr("open"), openSettings, not applying))
    add("displays", "displays_note", button(tr("open"), function()
      noctalia.togglePanel("after-hours/ambient-instrument:displays")
    end, not applying))
  end

  local nav = {}
  for _, target in ipairs(sections) do
    local active = section == target
    table.insert(nav, ui.row({ key = "studio-nav-" .. target, width = 144, height = 38,
      align = "center", gap = 8, paddingH = 8, radius = 6,
      fill = active and "surface_container_high" or nil,
      onClick = not applying and function() section = target; render() end or nil }, {
      ui.box({ width = 3, height = 15, radius = 1, fill = active and "primary" or nil }),
      ui.label({ text = tr(target), fontWeight = active and "bold" or "normal", fontSize = 14 }),
    }))
  end
  local status = statusText ~= "" and statusText or tr(pending and "draft" or "applied")
  local statusView = pending and ui.row({ gap = 7, align = "center", paddingH = 9, paddingV = 5,
      radius = 5, fill = "primary_container" }, {
      ui.box({ width = 3, height = 13, radius = 1, fill = "primary" }),
      label(status, 13, "on_primary_container"),
    }) or label(status, 13, "on_surface_variant")
  local statusRow = ui.row({ align = "center" }, { statusView, ui.spacer({ flexGrow = 1 }) })
  panel.render(ui.column({ gap = 12, padding = 12, align = "stretch", flexGrow = 1,
    fill = "surface", radius = 8 }, {
    ui.row({ align = "center", gap = 10 }, {
      ui.label({ text = tr("title"), fontSize = 29, fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "close", variant = "ghost", tooltip = tr("close"),
        enabled = not applying, onClick = function() panel.close() end }),
    }),
    ui.separator({ color = "outline_variant/0.55" }),
    ui.row({ gap = 22, align = "stretch", flexGrow = 1 }, {
      ui.column({ width = 160, padding = 8, gap = 4, align = "stretch",
        fill = "surface_container_low", radius = 8 }, nav),
      ui.column({ gap = 8, flexGrow = 1, align = "stretch" }, {
        ui.row({ gap = 12, align = "center" }, {
          ui.label({ text = tr(section), fontSize = 21, fontWeight = "medium", flexGrow = 1 }),
          headingPreview,
        }),
        ui.scroll({ key = "studio-page-" .. section, flexGrow = 1, align = "stretch", gap = 3 }, rows),
      }),
    }),
    ui.separator({ color = "outline_variant/0.55" }),
    statusRow,
    ui.row({ gap = 8, align = "center" }, {
      button(interrupted and tr("try_recovery") or tr("undo_last"), "undoLast",
        not applying and (interrupted ~= nil or lastRollback ~= nil)),
      ui.spacer({ flexGrow = 1 }),
      button(interrupted and tr("keep_current") or tr("discard"),
        interrupted and keepChanges or function() resetDraft(); statusText = ""; render() end,
        not applying and (interrupted ~= nil or pending)),
      button(tr("apply"), applySelected, not applying and not interrupted and pending,
        pending and "primary" or "ghost"),
    }),
  }))
end

function onOpen(_context)
  if applying then render(); return end
  resetDraft()
  statusText = ""
  local record = loadJournal()
  if journalApplied(record) or journalRestored(record) then
    local wasRestored = journalRestored(record)
    -- Updating a plugin-level Noctalia setting reloads this plugin, which can
    -- interrupt the last config-set callback after its value is already
    -- durable. Finalize only when the complete apply or undo is observable.
    applying = true
    saveJournal("applied", wasRestored and {} or record.steps,
      wasRestored and 0 or record.count, function(saved)
      applying = false
      if saved then
        interrupted = nil
        if wasRestored then lastRollback = nil else lastRollback = record.steps end
        statusText = tr(wasRestored and "restore_ok" or "applied_ok")
      else
        interrupted = record
        statusText = tr("recovery_record")
      end
      refreshState()
      render()
    end)
    render()
    return
  end
  interrupted = record and record.phase ~= "applied" and record or nil
  lastRollback = record and record.phase == "applied" and #record.steps > 0 and record.steps or nil
  if interrupted then statusText = tr("interrupted") end
  refreshState()
  render()
end

function onIpc(event, _payload)
  if event == "apply" then
    applySelected()
  elseif event == "undo" then
    undoLast()
  end
end

function onConfigChanged()
  refreshState()
  if not applying then render() end
end
