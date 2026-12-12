-- After Hours STUDIO for Noctalia 5.6.
--
-- STUDIO is a composition layer, not a second Settings application. It keeps
-- three decisions independent: palette, wallpaper and visual arrangement.
-- Palette and wallpaper use Noctalia's persisted appearance actions. Layout
-- uses the native config-set path for a small allowlisted set of bar and dock
-- fields. Favorites, widget placement, plugin settings and user-created
-- widgets are never written here.

local root = noctalia.getConfig("asset_root") or ""
local activeMode = noctalia.getSetting("theme.mode") or ""
local activePalette = noctalia.getSetting("theme.custom_palette") or ""
local activeSource = noctalia.getSetting("theme.source") or "custom"
local applying = false
local statusText = ""
local lastRollback = nil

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
}

-- These are visual arrangements, not complete profiles. Each one writes only
-- the bar geometry and dock geometry listed below. Native Settings owns all
-- other configuration, including favorites, widgets and personal modules.
local layouts = {
  {
    id = "quiet_top", label = "Compact top",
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
    id = "side_rail", label = "Left dock",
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
    id = "low_desk", label = "Bottom bar",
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
  noctalia.runAsync(args, function(result)
    local stdout = result.stdout or ""
    local stderr = result.stderr or ""
    if result.exitCode ~= 0 or stdout:sub(1, 6) == "error:" or stderr:sub(1, 6) == "error:" then
      done(false, stderr ~= "" and stderr or (stdout ~= "" and stdout or "Noctalia rejected the change."))
      return
    end
    done(true, stdout)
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

local function operation(argv, inverse, stillApplied)
  return { argv = argv, inverse = inverse, stillApplied = stillApplied }
end

local function configOperation(path, value, previous)
  local encoded = tomlValue(value)
  local prior = tomlValue(previous)
  if encoded == nil or prior == nil then return nil end
  return operation({ "noctalia", "msg", "config-set", path, encoded },
    { "noctalia", "msg", "config-set", path, prior },
    function() return sameValue(noctalia.getSetting(path), value) end)
end

local function applyOperations(operations, index, done)
  if index > #operations then
    done(true)
    return
  end
  local current = operations[index]
  run(current.argv, function(ok, detail)
    if not ok then
      done(false, detail, index - 1)
      return
    end
    applyOperations(operations, index + 1, done)
  end)
end

local function restoreSnapshot(operations, done, count)
  local function restore(index, allRestored)
    if index == 0 then done(allRestored); return end
    run(operations[index].inverse, function(ok)
      restore(index - 1, ok and allRestored)
    end)
  end
  restore(count or #operations, true)
end

local function failAndRollback(state, detail, count)
  statusText = "Restoring the previous composition…"
  render()
  restoreSnapshot(state, function(restored)
    applying = false
    statusText = restored and "Nothing was changed · the previous composition was restored"
      or "Recovery was incomplete · open Settings to inspect the composition"
    if restored then
      noctalia.notify("STUDIO change cancelled", "The previous appearance and arrangement were restored.")
    else
      noctalia.notifyError("STUDIO recovery incomplete", detail or "Open Settings to inspect the appearance.")
    end
    render()
  end, count)
end

local function wallpaperOperations(wallpaper)
  local outputs = outputList()
  local operations = {}
  for index, output in ipairs(outputs) do
    local filename = #outputs == 1 and wallpaper.single or (index == 1 and wallpaper.left or wallpaper.right)
    local path = asset(filename)
    if not validAsset(path) then return nil, "The selected wallpaper is not available." end
    local prior = noctalia.wallpaperPath(output.name)
    if not validAsset(prior) then return nil, "Set a local wallpaper in Settings before replacing it here." end
    if path ~= prior then
      table.insert(operations, operation({ "noctalia", "msg", "wallpaper-set", output.name, path },
        { "noctalia", "msg", "wallpaper-set", output.name, prior },
        function() return noctalia.wallpaperPath(output.name) == path end))
    end
  end
  if #outputs == 0 then return nil, "No active display was available." end
  return operations
end

local function layoutOperations(layout)
  local prior = snapshotLayout()
  if not prior.barName then return nil end
  local operations = {}
  for _, field in ipairs(layoutFields) do
    local op = configOperation("bar." .. prior.barName .. "." .. field, layout.bar[field], prior.bar[field])
    if not op then return nil end
    if not sameValue(layout.bar[field], prior.bar[field]) then table.insert(operations, op) end
  end
  for _, field in ipairs(dockFields) do
    local op = configOperation("dock." .. field, layout.dock[field], prior.dock[field])
    if not op then return nil end
    if not sameValue(layout.dock[field], prior.dock[field]) then table.insert(operations, op) end
  end
  return operations
end

local function beginApply(operations)
  if applying then return end
  if operations == nil or #operations == 0 then
    statusText = "There is nothing to apply in this selection"
    render()
    return
  end
  applying = true
  statusText = "Applying changes…"
  render()
  applyOperations(operations, 1, function(ok, detail, count)
    if not ok then
      failAndRollback(operations, detail, count)
      return
    end
    lastRollback = operations
    applying = false
    selectedPalette, selectedWallpaper, selectedLayout = "", "", ""
    statusText = "Changes applied."
    render()
  end)
end

local function applySelected()
  if applying then return end
  local operations = {}
  if selectedPalette ~= "" then
    local palette = findById(palettes, selectedPalette)
    local prior = { mode = activeMode, source = activeSource, palette = activePalette }
    if prior.mode == "" or prior.source ~= "custom" or prior.palette == "" then
      statusText = "Select a custom color scheme in Settings before changing it here."
      render()
      return
    end
    if palette.mode ~= prior.mode then
      table.insert(operations, operation({ "noctalia", "msg", "theme-mode-set", palette.mode },
        { "noctalia", "msg", "theme-mode-set", prior.mode },
        function() return noctalia.getSetting("theme.mode") == palette.mode end))
    end
    if palette.name ~= prior.palette then
      table.insert(operations, operation({ "noctalia", "msg", "color-scheme-set", "custom", palette.name },
        { "noctalia", "msg", "color-scheme-set", prior.source, prior.palette },
        function()
          return noctalia.getSetting("theme.source") == "custom"
            and paletteId(noctalia.getSetting("theme.custom_palette")) == palette.id
        end))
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
      statusText = "Studio could not read the bar and dock settings. Open Settings to check them."
      render()
      return
    end
    for _, op in ipairs(changes) do table.insert(operations, op) end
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
  { id = "palette", label = "Colors", items = palettes },
  { id = "wallpaper", label = "Wallpaper", items = wallpapers },
  { id = "layout", label = "Bar and dock", items = layouts },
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
end

function undoLast()
  if applying or lastRollback == nil then return end
  for _, op in ipairs(lastRollback) do
    if not op.stillApplied() then
      statusText = "Settings changed since Apply. Undo was skipped."
      render()
      return
    end
  end
  applying = true
  statusText = "Restoring the previous settings…"
  render()
  restoreSnapshot(lastRollback, function(ok)
    applying = false
    if ok then
      lastRollback = nil
      resetDraft()
      statusText = "Previous settings restored."
    else
      statusText = "Some settings could not be restored. Check Settings."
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
  local bar = ui.box({ width = 214, height = 8, radius = 2, fill = swatches[3] })
  local dock = ui.box({ width = vertical and 12 or 68, height = vertical and 54 or 10, radius = 3, fill = swatches[2] })
  local middle = ui.row({ gap = 9, height = 57, align = "center" }, {
    left and dock or ui.box({ width = 12, height = 1 }),
    ui.box({ width = 82, height = 42, radius = 3, fill = swatches[2] .. "66" }),
    ui.box({ width = 82, height = 42, radius = 3, fill = swatches[2] .. "44" }),
    right and dock or ui.box({ width = 12, height = 1 }),
  })
  local children = {}
  if top then table.insert(children, bar) end
  table.insert(children, middle)
  if not vertical then table.insert(children, dock) end
  if not top then table.insert(children, bar) end
  return ui.column({ width = 230, height = 104, padding = 8, gap = 4, align = "center", fill = swatches[1], radius = 6 }, children)
end

local function isPending()
  return selectedPalette ~= "" or selectedWallpaper ~= "" or selectedLayout ~= ""
end

local function pendingSummary(applied, draft)
  local changes = {}
  for _, item in ipairs(sections) do
    local id = draft[item.id]
    if id ~= "" then
      local choice = findById(item.items, id)
      table.insert(changes, item.label .. ": " .. choice.label)
    end
  end
  return table.concat(changes, "  ·  ")
end

function render()
  local applied = { palette = appliedPalette(), wallpaper = appliedWallpaper(), layout = appliedLayout() }
  local draft = { palette = selectedPalette, wallpaper = selectedWallpaper, layout = selectedLayout }
  local names = {}
  local tabs = {}
  local options = {}
  for _, item in ipairs(sections) do
    local current = applied[item.id]
    local picked = draft[item.id]
    table.insert(names, current and findById(item.items, current).label or "Custom")
    table.insert(tabs, button(item.label .. (picked ~= "" and " •" or ""), function()
      section = item.id
      render()
    end, not applying, section == item.id and "secondary" or "ghost"))
    if section == item.id then
      for _, choice in ipairs(item.items) do
        local name = choice.label
        if picked == choice.id then
          name = name .. " · Pending"
        elseif current == choice.id then
          name = name .. " · Applied"
        end
        table.insert(options, button(name, function()
          local value = choice.id ~= current and choice.id or ""
          if item.id == "palette" then selectedPalette = value end
          if item.id == "wallpaper" then selectedWallpaper = value end
          if item.id == "layout" then selectedLayout = value end
          statusText = ""
          render()
        end, not applying, picked == choice.id and "secondary" or "ghost"))
      end
    end
  end
  table.insert(tabs, button("Review", function() section = "review"; render() end,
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
      local name = id and findById(item.items, id).label or "Custom"
      table.insert(options, label(item.label, 12, "on_surface_variant"))
      table.insert(options, label(name .. (draft[item.id] ~= "" and " · Pending" or ""), 14, nil, 175))
    end
    if validAsset(path) then
      table.insert(preview, ui.image({ path = path, width = 230, height = 87, radius = 6, fit = "cover" }))
    end
    if layout then table.insert(preview, diagram(layout, palette.swatches)) end
    table.insert(preview, label("Wallpaper sample and layout diagram", 12, "on_surface_variant", 230))
  elseif section == "wallpaper" and validAsset(path) then
    table.insert(preview, ui.image({ path = path, width = 230, height = 132, radius = 6, fit = "cover" }))
    table.insert(preview, label("Wallpaper sample · first display", 12, "on_surface_variant", 230))
  elseif section == "layout" and layout then
    table.insert(preview, diagram(layout, palette.swatches))
    table.insert(preview, label("Layout diagram", 12, "on_surface_variant"))
  elseif section == "palette" and (applied.palette or draft.palette ~= "") then
    local swatches = {}
    for _, color in ipairs(palette.swatches) do
      table.insert(swatches, ui.box({ width = 70, height = 88, fill = color, radius = 4 }))
    end
    table.insert(preview, ui.row({ gap = 5 }, swatches))
    table.insert(preview, label(palette.label .. " · " .. (palette.mode == "light" and "Light" or "Dark"), 14))
  else
    table.insert(preview, label("Custom settings", 16))
    table.insert(preview, label("Choose a preset to preview it.", 13, "on_surface_variant", 220))
  end
  if section == "layout" then
    table.insert(preview, label("Keeps favorites and widgets.", 13, "on_surface_variant", 230))
  end
  local appliedSummary = "Applied · " .. table.concat(names, " / ")
  local draftSummary = pendingSummary(applied, draft)

  panel.render(ui.column({ height = 492, gap = 10, padding = 12, align = "stretch" }, {
    ui.row({ gap = 12, align = "center" }, {
      ui.label({ text = "Studio", fontSize = 30, fontWeight = "bold", flexGrow = 1 }),
      button("Settings", function() noctalia.openSettings() end, not applying),
      ui.button({ glyph = "close", variant = "ghost", tooltip = "Close Studio", enabled = not applying, onClick = function() panel.close() end }),
    }),
    ui.column({ gap = 2, align = "start" }, {
      label(appliedSummary, 13, "on_surface_variant", 480),
      label(draftSummary ~= "" and ("Draft · " .. draftSummary) or "No draft selected", 12,
        draftSummary ~= "" and "primary" or "on_surface_variant", 480),
    }),
    ui.row({ gap = 6 }, tabs),
    ui.separator({ color = "outline_variant/0.55" }),
    ui.scroll({ height = 222, align = "stretch", key = "page-" .. section }, {
      ui.row({ gap = 18, align = "start" }, {
        ui.column({ width = 195, gap = 3, align = "start" }, options),
        ui.column({ gap = 8, align = "start" }, preview),
      }),
    }),
    ui.spacer({ flexGrow = 1 }),
    ui.separator({ color = "outline_variant/0.55" }),
    label(statusText ~= "" and statusText or (isPending() and "Pending changes" or "No pending changes"), 13, "on_surface_variant", 480),
    ui.row({ gap = 8, align = "center" }, {
      button("Undo last", "undoLast", not applying and lastRollback ~= nil),
      ui.spacer({ flexGrow = 1 }),
      button("Discard", function() resetDraft(); statusText = ""; render() end, not applying and isPending()),
      button("Apply changes", applySelected, not applying and isPending(), "primary"),
    }),
  }))
end

function onOpen(_context)
  resetDraft()
  statusText = ""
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
