-- After Hours STUDIO for Noctalia 5.6.
--
-- STUDIO is a composition layer, not a second Settings application. It keeps
-- three decisions independent: palette, wallpaper and visual arrangement.
-- Palette and wallpaper use Noctalia's persisted appearance actions. Layout
-- uses the native config-set path for a small allowlisted set of bar and dock
-- fields. Favorites, widget placement, plugin settings and user-created
-- widgets are never written here.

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
    mode = "dark", swatches = { "#182A2B", "#9BBFB6", "#E8B782" },
  },
  {
    id = "observatory", label = "Observatory", name = "Observatory",
    mode = "dark", swatches = { "#111A32", "#314B73", "#D7B56D" },
  },
  {
    id = "paper", label = "Paper", name = "Paper",
    mode = "light", swatches = { "#F6F0E7", "#8E6758", "#284B63" },
  },
  {
    id = "atelier", label = "Atelier", name = "Atelier",
    mode = "dark", swatches = { "#17151E", "#C47E5A", "#E6C07B" },
  },
  {
    id = "tidal", label = "Tidal", name = "Tidal",
    mode = "dark", swatches = { "#101A27", "#3C7A8F", "#B6D7D1" },
  },
  {
    id = "dusk", label = tr("dusk"), name = "Dusk",
    mode = "dark", swatches = { "#1F152A", "#F4B860", "#D95B96" },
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
local selectedDockSize = nil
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

local section = "palette"

local sections = {
  { id = "palette", label = tr("colors"), items = palettes },
  { id = "wallpaper", label = tr("wallpaper"), items = wallpapers },
  { id = "layout", label = tr("bar_dock"), items = layouts },
}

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
  selectedDockSize = nil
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

local function diagram(layout, swatches)
  local left = layout.dock.position == "left"
  local right = layout.dock.position == "right"
  local vertical = left or right
  local top = layout.bar.position == "top"
  local bar = ui.box({ width = 234, height = 7, radius = 2, fill = swatches[3] })
  local dock = ui.box({ width = vertical and 12 or 68, height = vertical and 54 or 10, radius = 3, fill = swatches[2] })
  local middle = ui.row({ gap = 9, width = 244, height = 57, align = "center" }, {
    left and dock or ui.box({ width = 12, height = 1 }),
    ui.box({ width = 92, height = 42, radius = 3, fill = swatches[2] .. "66" }),
    ui.box({ width = 92, height = 42, radius = 3, fill = swatches[2] .. "44" }),
    right and dock or ui.box({ width = 12, height = 1 }),
  })
  local children = {}
  if top then table.insert(children, bar) end
  table.insert(children, middle)
  if not vertical then table.insert(children, dock) end
  if not top then table.insert(children, bar) end
  return ui.column({ width = 250, height = 104, padding = 8, gap = 4, align = "center", fill = swatches[1], radius = 6 }, children)
end

local function swatchStrip(swatches)
  local cells = {}
  for _, color in ipairs(swatches) do
    table.insert(cells, ui.box({ width = 42, height = 42, fill = color,
      border = "outline_variant", borderWidth = 1, radius = 5 }))
  end
  return ui.row({ gap = 6, align = "center" }, cells)
end

local function tileSwatches(swatches)
  local cells = {}
  for _, color in ipairs(swatches) do
    table.insert(cells, ui.box({ width = 9, height = 9, fill = color,
      border = "outline_variant/0.55", borderWidth = 1, radius = 5 }))
  end
  return ui.row({ gap = 3, align = "center" }, cells)
end

local function isPending()
  return selectedPalette ~= "" or selectedWallpaper ~= "" or selectedLayout ~= ""
    or selectedDockSize ~= nil or selectedOverviewLayout ~= ""
end

local function stateChip(item, current, picked)
  local pending = picked ~= ""
  local id = pending and picked or current
  local choice = id and findById(item.items, id)
  local value = choice and choice.label or tr("custom")
  local state = pending and tr("draft") or tr("applied")
  local heading = tr("summary_" .. item.id)
  local accent = pending and "primary" or "on_surface_variant"
  return ui.column({
    width = 151, height = 43, padding = 7, gap = 2, align = "start",
    fill = pending and "primary/0.16" or "surface_container/0.46",
    border = pending and "primary" or "outline_variant/0.38",
    borderWidth = pending and 2 or 0, radius = 9,
  }, {
    ui.row({ gap = 5, align = "center" }, {
      ui.box({ width = 6, height = 6, radius = 3, fill = accent }),
      ui.label({ text = heading .. " · " .. state, fontSize = 10,
        color = pending and "primary" or "on_surface_variant", maxWidth = 130, maxLines = 1 }),
    }),
    ui.label({ text = value, fontSize = 12, color = pending and "primary" or "on_surface",
      maxWidth = 135, maxLines = 1 }),
  })
end

local function choose(item, choice, current)
  local value = choice.id ~= current and choice.id or ""
  if item.id == "palette" then selectedPalette = value end
  if item.id == "wallpaper" then selectedWallpaper = value end
  if item.id == "layout" then selectedLayout = value end
  statusText = ""
  render()
end

local function layoutMark(layout, swatches)
  local vertical = layout.dock.position == "left" or layout.dock.position == "right"
  local dock = ui.box({
    width = vertical and 7 or 52, height = vertical and 34 or 6,
    radius = 2, fill = swatches[2],
  })
  local content = ui.column({ width = 52, height = 34, gap = 3, align = "center" }, {
    ui.box({ width = 46, height = 5, radius = 2, fill = swatches[3] }),
    ui.row({ gap = 3, align = "center" }, {
      ui.box({ width = 20, height = 22, radius = 2, fill = swatches[2] .. "88" }),
      ui.box({ width = 24, height = 22, radius = 2, fill = swatches[2] .. "55" }),
    }),
  })
  if vertical then
    return ui.row({ width = 68, height = 44, gap = 5, align = "center", justify = "center" }, {
      layout.dock.position == "left" and dock or ui.box({ width = 1, height = 1 }),
      content,
      layout.dock.position == "right" and dock or ui.box({ width = 1, height = 1 }),
    })
  end
  return ui.column({ width = 68, height = 44, gap = 3, align = "center", justify = "center" }, {
    layout.bar.position == "top" and ui.box({ width = 52, height = 5, radius = 2, fill = swatches[3] }) or ui.box({ width = 1, height = 1 }),
    ui.row({ gap = 3, align = "center" }, {
      layout.dock.position == "left" and dock or ui.box({ width = 1, height = 1 }),
      content,
      layout.dock.position == "right" and dock or ui.box({ width = 1, height = 1 }),
    }),
    layout.bar.position ~= "top" and ui.box({ width = 52, height = 5, radius = 2, fill = swatches[3] }) or ui.box({ width = 1, height = 1 }),
  })
end

local function choiceTile(item, choice, current, picked)
  local isPendingChoice = picked == choice.id
  local isAppliedChoice = current == choice.id
  local paletteChoice = item.id == "layout"
    and (selectedPalette ~= "" and selectedPalette or appliedPalette() or "viaduct")
    or choice.id
  local palette = findById(palettes, paletteChoice)
  local visual
  if item.id == "layout" then
    visual = layoutMark(choice, palette.swatches)
  else
    local wallpaper = findById(wallpapers, choice.id)
    local imagePath = wallpaper and asset(wallpaper.single) or ""
    visual = validAsset(imagePath)
      and ui.image({ path = imagePath, width = 68, height = 44, radius = 6, fit = "cover" })
      or ui.box({ width = 68, height = 44, radius = 6, fill = palette.swatches[1] })
  end
  local status = isPendingChoice and tr("pending") or (isAppliedChoice and tr("applied") or "")
  local statusNode = status ~= ""
    and ui.row({ gap = 5, align = "center" }, {
      ui.box({ width = 6, height = 6, radius = 3,
        fill = isPendingChoice and "primary" or "secondary" }),
      label(status, 10, isPendingChoice and "primary" or "on_surface_variant", 108),
    })
    or ui.box({ width = 1, height = 1 })
  local fill = isPendingChoice and "primary/0.20"
    or (isAppliedChoice and "surface_container_high/0.76" or "surface_container/0.38")
  local border = isPendingChoice and "primary" or "outline_variant/0.42"
  local tileVisual
  if item.id == "palette" then
    tileVisual = ui.column({ gap = 4, align = "start" }, {
      visual,
      tileSwatches(palette.swatches),
    })
  else
    tileVisual = visual
  end
  return ui.column({
    key = "studio-choice:" .. item.id .. ":" .. choice.id,
    width = 208, height = item.id == "palette" and 76 or 64,
    padding = 7, radius = 10, gap = 8, align = "center",
    fill = fill, border = border, borderWidth = isPendingChoice and 2 or 0,
    onClick = function() choose(item, choice, current) end,
  }, {
    ui.row({ gap = 10, align = "center", width = 194 }, {
      tileVisual,
      ui.column({ gap = 3, align = "start", flexGrow = 1 }, {
        label(choice.label, 13, isPendingChoice and "primary" or "on_surface", 112),
        statusNode,
      }),
    }),
  })
end

function render()
  local applied = { palette = appliedPalette(), wallpaper = appliedWallpaper(), layout = appliedLayout() }
  local draft = { palette = selectedPalette, wallpaper = selectedWallpaper, layout = selectedLayout }
  local tabs = {}
  local options = {}
  local switcherControl
  for _, item in ipairs(sections) do
    local current = applied[item.id]
    local picked = draft[item.id]
    table.insert(tabs, button(item.label .. (picked ~= "" and " •" or ""), function()
      section = item.id
      render()
    end, not applying, section == item.id and "secondary" or "ghost"))
    if section == item.id then
      if item.id == "layout" then
        local currentSize = tonumber(noctalia.getSetting("dock.icon_size")) or 53
        local preset = selectedLayout ~= "" and findById(layouts, selectedLayout) or nil
        local effectiveSize = selectedDockSize or (preset and preset.dock.icon_size) or currentSize
        local sizeState = (selectedDockSize ~= nil or selectedLayout ~= "") and tr("draft") or tr("applied")
        table.insert(options, ui.column({ gap = 6, padding = 8, fill = "surface_container_low",
          border = "outline_variant/0.55", borderWidth = 1, radius = 8 }, {
          ui.label({ text = tr("dock_size") .. " · " .. sizeState, fontSize = 12,
            color = "on_surface_variant", maxLines = 1 }),
          ui.row({ gap = 6, align = "center" }, {
            ui.button({ text = "−", controlSize = "sm", variant = "ghost", enabled = not applying
              and effectiveSize > 32, onClick = function()
                selectedDockSize = math.max(32, effectiveSize - 4)
                statusText = ""
                render()
              end }),
            ui.label({ text = tostring(effectiveSize) .. " px", width = 64, textAlign = "center",
              fontSize = 14, fontWeight = "medium" }),
            ui.button({ text = "+", controlSize = "sm", variant = "ghost", enabled = not applying
              and effectiveSize < 96, onClick = function()
                selectedDockSize = math.min(96, effectiveSize + 4)
                statusText = ""
                render()
              end }),
          }),
        }))
        local overviewValue = selectedOverviewLayout ~= "" and selectedOverviewLayout or appliedOverviewLayout()
        local overviewDisplayValue = (overviewValue == "lanes" or overviewValue == "focus_strip"
          or overviewValue == "storyboard") and "desktop_strip" or overviewValue
        local overviewOptions = { tr("overview_layout_quick"), tr("overview_layout_desktops") }
        local overviewIndex = overviewDisplayValue == "desktop_strip" and 1 or 0
        switcherControl = ui.column({ gap = 6, padding = 8, fill = "surface_container_low",
          border = "outline_variant/0.55", borderWidth = 1, radius = 8 }, {
          ui.label({ text = tr("overview_layout_short") .. " · " ..
            (selectedOverviewLayout ~= "" and tr("draft") or tr("applied")), fontSize = 12,
            color = "on_surface_variant", maxLines = 1 }),
          ui.select({ key = "studio-overview-layout", options = overviewOptions,
            selectedIndex = overviewIndex, controlSize = "sm", enabled = not applying,
            onChange = function(position)
              local values = { "quick_switcher", "desktop_strip" }
              local nextValue = values[tonumber(position or 0) + 1]
              if nextValue then
                selectedOverviewLayout = nextValue ~= appliedOverviewLayout() and nextValue or ""
                statusText = ""
                render()
              end
            end }),
        })
      end
      for _, choice in ipairs(item.items) do
        table.insert(options, choiceTile(item, choice, current, picked))
      end
    end
  end
  table.insert(tabs, button(tr("review"), function() section = "review"; render() end,
    not applying, section == "review" and "secondary" or "ghost"))

  local palette = findById(palettes, selectedPalette ~= "" and selectedPalette or applied.palette)
  local wallpaperId = selectedWallpaper ~= "" and selectedWallpaper or applied.wallpaper
  local outputs = outputList()
  local path = #outputs > 0 and noctalia.wallpaperPath(outputs[1].name) or ""
  if wallpaperId then
    local wallpaper = findById(wallpapers, wallpaperId)
    path = asset(#outputs > 1 and wallpaper.left or wallpaper.single)
  end
  local layoutId = selectedLayout ~= "" and selectedLayout or applied.layout
  local layout = layoutId and findById(layouts, layoutId)
  local preview = {}
  if section == "review" then
    for _, item in ipairs(sections) do
      local id = draft[item.id] ~= "" and draft[item.id] or applied[item.id]
      local name = id and findById(item.items, id).label or tr("custom")
      table.insert(options, label(item.label, 12, "on_surface_variant"))
      table.insert(options, label(name .. (draft[item.id] ~= "" and " · " .. tr("pending") or ""), 14, nil, 175))
    end
    if validAsset(path) then
      table.insert(preview, ui.image({ path = path, width = 230, height = 87, radius = 6, fit = "cover" }))
    end
    if layout then table.insert(preview, diagram(layout, palette.swatches)) end
    table.insert(preview, label(tr("wallpaper_sample_layout"), 12, "on_surface_variant", 250))
  elseif section == "wallpaper" and validAsset(path) then
    table.insert(preview, ui.image({ path = path, width = 250, height = 118, radius = 7, fit = "cover" }))
    table.insert(preview, label(tr("wallpaper_sample_first"), 12, "on_surface_variant", 250))
  elseif section == "layout" and layout then
    table.insert(preview, diagram(layout, palette.swatches))
    table.insert(preview, label(tr("layout_diagram"), 12, "on_surface_variant", 250))
  elseif section == "palette" and (applied.palette or draft.palette ~= "") then
    if validAsset(path) then
      table.insert(preview, ui.image({ path = path, width = 250, height = 96, radius = 7, fit = "cover" }))
      table.insert(preview, label(tr("current_wallpaper_palette"), 11, "on_surface_variant", 250))
    end
    table.insert(preview, swatchStrip(palette.swatches))
    table.insert(preview, label(palette.label .. " · " .. (palette.mode == "light" and tr("light") or tr("dark")), 14, nil, 250))
    if layout then
      table.insert(preview, diagram(layout, palette.swatches))
      table.insert(preview, label(tr("current_bar_dock"), 11, "on_surface_variant", 250))
    end
  else
    table.insert(preview, label(tr("custom_settings"), 16))
    table.insert(preview, label(tr("choose_preset"), 13, "on_surface_variant", 250))
  end
  if section == "layout" then
    table.insert(preview, label(tr("layout_only"), 13, "on_surface_variant", 250))
    table.insert(preview, 1, switcherControl)
  end
  local summary = {
    ui.row({ gap = 8, align = "center" }, {
      stateChip(sections[1], applied.palette, draft.palette),
      stateChip(sections[2], applied.wallpaper, draft.wallpaper),
      stateChip(sections[3], applied.layout, draft.layout),
    }),
  }
  local body = {
    ui.row({ gap = 12, align = "center" }, {
      ui.label({ text = tr("title"), fontSize = 30, fontWeight = "bold", flexGrow = 1 }),
      button(tr("settings"), openSettings, not applying),
      ui.button({ glyph = "close", variant = "ghost", tooltip = tr("close"), enabled = not applying, onClick = function() panel.close() end }),
    }),
    ui.column({ gap = 2, align = "start" }, summary),
    ui.row({ gap = 6 }, tabs),
    ui.separator({ color = "outline_variant/0.55" }),
    ui.row({ gap = 18, align = "stretch", flexGrow = 1 }, {
      ui.scroll({ width = 208, flexGrow = 1, align = "stretch", key = "options-" .. section }, options),
      ui.column({ width = 250, gap = 8, align = "start" }, preview),
    }),
    ui.separator({ color = "outline_variant/0.55" }),
    ui.row({ gap = 8, align = "center" }, {
      button(interrupted and tr("try_recovery") or tr("undo_last"), "undoLast", not applying and (interrupted ~= nil or lastRollback ~= nil)),
      ui.spacer({ flexGrow = 1 }),
      button(interrupted and tr("keep_current") or tr("discard"), interrupted and keepChanges or function() resetDraft(); statusText = ""; render() end, not applying and (interrupted ~= nil or isPending())),
      button(tr("apply"), applySelected, not applying and not interrupted and isPending(),
        not applying and not interrupted and isPending() and "primary" or "ghost"),
    }),
  }
  if statusText ~= "" then table.insert(body, #body, label(statusText, 13, "on_surface_variant", 480)) end
  panel.render(ui.column({ flexGrow = 1, gap = 10, padding = 12, align = "stretch" }, body))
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
