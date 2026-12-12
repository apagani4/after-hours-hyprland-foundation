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
local statusText = "Choose a palette, a background and a layout independently"
local lastRollback = nil

local palettes = {
  {
    id = "viaduct", label = "Viaduct", note = "Gouache at dusk", name = "Viaduct",
    mode = "dark", swatches = { "#182A2B", "#9BBFB6", "#E8B782" },
  },
  {
    id = "observatory", label = "Observatory", note = "Night geography / quiet focus", name = "Observatory",
    mode = "dark", swatches = { "#111A32", "#314B73", "#D7B56D" },
  },
  {
    id = "paper", label = "Paper", note = "Light surface / clear work", name = "Paper",
    mode = "light", swatches = { "#F6F0E7", "#8E6758", "#284B63" },
  },
  {
    id = "atelier", label = "Atelier", note = "Ink and pigment / warm depth", name = "Atelier",
    mode = "dark", swatches = { "#17151E", "#C47E5A", "#E6C07B" },
  },
  {
    id = "tidal", label = "Tidal", note = "Blue hour / low contrast", name = "Tidal",
    mode = "dark", swatches = { "#101A27", "#3C7A8F", "#B6D7D1" },
  },
}

local wallpapers = {
  {
    id = "viaduct", label = "Viaduct", note = "Original gouache crop", left = "viaduct.jpg",
    right = "viaduct.jpg", single = "viaduct.jpg", preview = "viaduct.jpg",
  },
  {
    id = "observatory", label = "Observatory", note = "Public-domain night atlas", left = "observatory-left.jpg",
    right = "observatory-right.jpg", single = "observatory-single.jpg", preview = "previews/observatory-composition.svg",
  },
  {
    id = "paper", label = "Paper", note = "Quiet illustrated surface", left = "paper-left.svg",
    right = "paper-right.svg", single = "paper-left.svg", preview = "previews/paper-composition.svg",
  },
  {
    id = "atelier", label = "Atelier", note = "Warm ink and pigment", left = "atelier-left.svg",
    right = "atelier-right.svg", single = "atelier-left.svg", preview = "previews/atelier-composition.svg",
  },
  {
    id = "tidal", label = "Tidal", note = "Blue hour field", left = "tidal-left.svg",
    right = "tidal-right.svg", single = "tidal-left.svg", preview = "previews/tidal-composition.svg",
  },
}

-- These are visual arrangements, not complete profiles. Each one writes only
-- the bar geometry and dock geometry listed below. Native Settings owns all
-- other configuration, including favorites, widgets and personal modules.
local layouts = {
  {
    id = "quiet_top", label = "Quiet top", note = "A light bar with a reserved everyday dock",
    bar = {
      position = "top", thickness = 50, margin_edge = 8, margin_ends = 24, padding = 10,
      widget_spacing = 14, background_opacity = 0.10, radius = 0, shadow = false,
      reserve_space = true, compositor_blur = true,
    },
    dock = {
      position = "bottom", icon_size = 64, main_axis_padding = 16, cross_axis_padding = 10,
      item_spacing = 10, margin_edge = 18, radius = 24, reserve_space = true,
      magnification = true, magnification_scale = 1.20,
    },
  },
  {
    id = "side_rail", label = "Side rail", note = "A vertical application rail with a compact top line",
    bar = {
      position = "top", thickness = 44, margin_edge = 10, margin_ends = 28, padding = 12,
      widget_spacing = 10, background_opacity = 0.82, radius = 16, shadow = true,
      reserve_space = true, compositor_blur = true,
    },
    dock = {
      position = "left", icon_size = 56, main_axis_padding = 18, cross_axis_padding = 12,
      item_spacing = 10, margin_edge = 16, radius = 20, reserve_space = true,
      magnification = false, magnification_scale = 1.08,
    },
  },
  {
    id = "low_desk", label = "Low desk", note = "A broad lower horizon for focused work",
    bar = {
      position = "bottom", thickness = 42, margin_edge = 12, margin_ends = 18, padding = 12,
      widget_spacing = 10, background_opacity = 0.86, radius = 18, shadow = true,
      reserve_space = true, compositor_blur = true,
    },
    dock = {
      position = "bottom", icon_size = 56, main_axis_padding = 20, cross_axis_padding = 10,
      item_spacing = 9, margin_edge = 74, radius = 22, reserve_space = false,
      magnification = true, magnification_scale = 1.16,
    },
  },
}

local selectedPalette = ""
local selectedWallpaper = ""
local selectedLayout = ""
local activeBarName = "observatory"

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
  table.sort(outputs, function(a, b) return a.x < b.x end)
  return outputs
end

local function findById(items, id)
  for _, item in ipairs(items) do
    if item.id == id then return item end
  end
  return items[1]
end

local function paletteId(value)
  if value == nil then return "observatory" end
  local candidate = string.lower(tostring(value))
  for _, palette in ipairs(palettes) do
    if candidate == palette.id or candidate == string.lower(palette.name) then
      return palette.id
    end
  end
  return "observatory"
end

local function safeBarName()
  local candidate = noctalia.getSetting("bar.order[0]") or activeBarName
  local allowed = { atelier = true, tidal = true, paper = true, observatory = true, viaduct = true, after_hours = true }
  return allowed[candidate] and candidate or "observatory"
end

local layoutFields = {
  "position", "thickness", "margin_edge", "margin_ends", "padding", "widget_spacing",
  "background_opacity", "radius", "shadow", "reserve_space", "compositor_blur",
}
local dockFields = {
  "position", "icon_size", "main_axis_padding", "cross_axis_padding", "item_spacing",
  "margin_edge", "radius", "reserve_space", "magnification", "magnification_scale",
}

local function snapshotLayout()
  activeBarName = safeBarName()
  local state = { barName = activeBarName, bar = {}, dock = {} }
  for _, field in ipairs(layoutFields) do
    state.bar[field] = noctalia.getSetting("bar." .. activeBarName .. "." .. field)
  end
  for _, field in ipairs(dockFields) do
    state.dock[field] = noctalia.getSetting("dock." .. field)
  end
  return state
end

local function snapshotAppearance()
  local state = {
    mode = activeMode, source = activeSource, palette = activePalette, wallpapers = {},
  }
  for _, output in ipairs(outputList()) do
    state.wallpapers[output.name] = noctalia.wallpaperPath(output.name)
  end
  return state
end

local function fullSnapshot()
  return { appearance = snapshotAppearance(), layout = snapshotLayout() }
end

local function operation(argv)
  return { argv = argv }
end

local function configOperation(path, value)
  local encoded = tomlValue(value)
  if encoded == nil then return nil end
  return operation({ "noctalia", "msg", "config-set", path, encoded })
end

local function applyOperations(operations, index, done)
  if index > #operations then
    done(true)
    return
  end
  local current = operations[index]
  run(current.argv, function(ok, detail)
    if not ok then
      done(false, detail)
      return
    end
    applyOperations(operations, index + 1, done)
  end)
end

local function appearanceRestoreOperations(state)
  local operations = {}
  local names = {}
  for name in pairs(state.wallpapers) do table.insert(names, name) end
  table.sort(names)
  for _, name in ipairs(names) do
    local path = state.wallpapers[name]
    if path ~= nil and path ~= "" then
      table.insert(operations, operation({ "noctalia", "msg", "wallpaper-set", name, path }))
    end
  end
  if state.mode ~= "" and state.mode ~= nil then
    table.insert(operations, operation({ "noctalia", "msg", "theme-mode-set", state.mode }))
  end
  if state.source ~= "" and state.source ~= nil and state.palette ~= "" and state.palette ~= nil then
    table.insert(operations, operation({ "noctalia", "msg", "color-scheme-set", state.source, state.palette }))
  end
  return operations
end

local function layoutRestoreOperations(state)
  local operations = {}
  for _, field in ipairs(layoutFields) do
    local op = configOperation("bar." .. state.barName .. "." .. field, state.bar[field])
    if op ~= nil then table.insert(operations, op) end
  end
  for _, field in ipairs(dockFields) do
    local op = configOperation("dock." .. field, state.dock[field])
    if op ~= nil then table.insert(operations, op) end
  end
  return operations
end

local function restoreSnapshot(state, done)
  local operations = appearanceRestoreOperations(state.appearance)
  local layoutOperations = layoutRestoreOperations(state.layout)
  for _, op in ipairs(layoutOperations) do table.insert(operations, op) end
  applyOperations(operations, 1, done)
end

local function failAndRollback(state, detail)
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
  end)
end

local function wallpaperOperations(wallpaper)
  local outputs = outputList()
  local operations = {}
  for index, output in ipairs(outputs) do
    local filename = #outputs == 1 and wallpaper.single or (index == 1 and wallpaper.left or wallpaper.right)
    local path = asset(filename)
    if not validAsset(path) then return nil, "The selected wallpaper is not available." end
    table.insert(operations, operation({ "noctalia", "msg", "wallpaper-set", output.name, path }))
  end
  if #operations == 0 then return nil, "No active output was available for the wallpaper." end
  return operations
end

local function layoutOperations(layout)
  activeBarName = safeBarName()
  local operations = {}
  for _, field in ipairs(layoutFields) do
    local op = configOperation("bar." .. activeBarName .. "." .. field, layout.bar[field])
    if op ~= nil then table.insert(operations, op) end
  end
  for _, field in ipairs(dockFields) do
    local op = configOperation("dock." .. field, layout.dock[field])
    if op ~= nil then table.insert(operations, op) end
  end
  return operations
end

local function beginApply(kind, operations, successText)
  if applying then return end
  if operations == nil or #operations == 0 then
    statusText = "There is nothing to apply in this selection"
    render()
    return
  end
  applying = true
  statusText = "Applying " .. kind .. "…"
  render()
  local previous = fullSnapshot()
  applyOperations(operations, 1, function(ok, detail)
    if not ok then
      failAndRollback(previous, detail)
      return
    end
    lastRollback = previous
    applying = false
    statusText = successText
    noctalia.notify("STUDIO updated", successText)
    render()
  end)
end

local function applySelected(kind)
  local operations = {}
  local detail = ""
  if kind == "palette" or kind == "mix" then
    local palette = findById(palettes, selectedPalette)
    table.insert(operations, operation({ "noctalia", "msg", "theme-mode-set", palette.mode }))
    table.insert(operations, operation({ "noctalia", "msg", "color-scheme-set", "custom", palette.name }))
    detail = "Palette changed · wallpaper and arrangement were preserved"
  end
  if kind == "wallpaper" or kind == "mix" then
    local wallpaper = findById(wallpapers, selectedWallpaper)
    local wallpaperOps, errorText = wallpaperOperations(wallpaper)
    if wallpaperOps == nil then
      statusText = errorText
      render()
      return
    end
    for _, op in ipairs(wallpaperOps) do table.insert(operations, op) end
    detail = kind == "mix" and "Composition applied · personal widgets and favorites were preserved"
      or "Wallpaper changed · palette and arrangement were preserved"
  end
  if kind == "layout" or kind == "mix" then
    local layout = findById(layouts, selectedLayout)
    for _, op in ipairs(layoutOperations(layout)) do table.insert(operations, op) end
    detail = kind == "mix" and "Composition applied · personal widgets and favorites were preserved"
      or "Arrangement changed · palette, wallpaper and widgets were preserved"
  end
  beginApply(kind, operations, detail)
end

local function inferWallpaper()
  local outputs = outputList()
  local path = #outputs > 0 and noctalia.wallpaperPath(outputs[1].name) or ""
  for _, wallpaper in ipairs(wallpapers) do
    if path ~= nil and path ~= "" and string.find(path, wallpaper.single, 1, true) then return wallpaper.id end
  end
  return selectedWallpaper ~= "" and selectedWallpaper or "observatory"
end

local function inferLayout()
  activeBarName = safeBarName()
  local barPosition = noctalia.getSetting("bar." .. activeBarName .. ".position") or "top"
  local dockPosition = noctalia.getSetting("dock.position") or "bottom"
  if dockPosition == "left" or dockPosition == "right" then return "side_rail" end
  if barPosition == "bottom" then return "low_desk" end
  return "quiet_top"
end

local function refreshState()
  activeMode = noctalia.getSetting("theme.mode") or activeMode
  activePalette = noctalia.getSetting("theme.custom_palette") or activePalette
  activeSource = noctalia.getSetting("theme.source") or activeSource
  -- Native Noctalia stores the human-readable palette name, while STUDIO
  -- uses stable lowercase ids for cards and operations.
  selectedPalette = paletteId(activePalette)
  selectedWallpaper = inferWallpaper()
  selectedLayout = inferLayout()
end

local function cardFill(selected)
  return selected and "primary/0.18" or "surface_container/0.68"
end

local function cardBorder(selected)
  return selected and "primary/0.78" or "outline_variant/0.42"
end

function closePicker()
  panel.close()
end

function openWidgetEditor()
  noctalia.runAsync({ "noctalia", "msg", "desktop-widgets-edit" })
  panel.close()
end

function undoLast()
  if applying or lastRollback == nil then return end
  applying = true
  statusText = "Restoring the previous STUDIO state…"
  render()
  local previous = lastRollback
  restoreSnapshot(previous, function(ok)
    applying = false
    if ok then
      lastRollback = nil
      refreshState()
      statusText = "Previous STUDIO state restored"
      noctalia.notify("STUDIO restored", "The last appearance and arrangement change were undone.")
    else
      statusText = "Recovery was incomplete · open Settings to inspect the composition"
      noctalia.notifyError("STUDIO recovery incomplete", "Open Settings to inspect the current configuration.")
    end
    render()
  end)
end

function selectPalette(id)
  if applying then return end
  selectedPalette = id
  statusText = "Palette staged · choose Apply palette or Apply selected mix"
  render()
end

function selectWallpaper(id)
  if applying then return end
  selectedWallpaper = id
  statusText = "Wallpaper staged · choose Apply wallpaper or Apply selected mix"
  render()
end

function selectLayout(id)
  if applying then return end
  selectedLayout = id
  statusText = "Arrangement staged · choose Apply arrangement or Apply selected mix"
  render()
end

function applyPalette()
  applySelected("palette")
end

function applyWallpaper()
  applySelected("wallpaper")
end

function applyLayout()
  applySelected("layout")
end

function applyMix()
  applySelected("mix")
end

local function paletteCards()
  local cards = {}
  for _, palette in ipairs(palettes) do
    local selected = selectedPalette == palette.id
    local swatches = {}
    for _, color in ipairs(palette.swatches) do
      table.insert(swatches, ui.box({ width = 24, height = 5, fill = color, radius = 3 }))
    end
    table.insert(cards, ui.column({
      key = "palette-" .. palette.id, width = 134, padding = 9, gap = 6, align = "start",
      fill = cardFill(selected), radius = 13, border = cardBorder(selected), borderWidth = selected and 1.5 or 1,
      onClick = function() selectPalette(palette.id) end,
    }, {
      ui.label({ text = palette.label, fontSize = 14, fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = palette.mode == "light" and "Light" or "Dark", fontSize = 10, color = "on_surface_variant" }),
      ui.row({ gap = 4 }, swatches),
    }))
  end
  return cards
end

local function wallpaperCards()
  local cards = {}
  for _, wallpaper in ipairs(wallpapers) do
    local selected = selectedWallpaper == wallpaper.id
    table.insert(cards, ui.column({
      key = "wallpaper-" .. wallpaper.id, width = 134, padding = 7, gap = 5, align = "start",
      fill = cardFill(selected), radius = 13, border = cardBorder(selected), borderWidth = selected and 1.5 or 1,
      onClick = function() selectWallpaper(wallpaper.id) end,
    }, {
      ui.image({ path = asset(wallpaper.preview), width = 120, height = 62, radius = 8, fit = "cover" }),
      ui.label({ text = wallpaper.label, fontSize = 13, fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = wallpaper.note, fontSize = 10, color = "on_surface_variant", maxLines = 1 }),
    }))
  end
  return cards
end

local function layoutCards()
  local cards = {}
  for _, layout in ipairs(layouts) do
    local selected = selectedLayout == layout.id
    local position = layout.dock.position == "left" and "Left rail" or (layout.bar.position == "bottom" and "Bottom bar" or "Top bar")
    table.insert(cards, ui.column({
      key = "layout-" .. layout.id, width = 214, padding = 10, gap = 5, align = "start",
      fill = cardFill(selected), radius = 13, border = cardBorder(selected), borderWidth = selected and 1.5 or 1,
      onClick = function() selectLayout(layout.id) end,
    }, {
      ui.row({ align = "center", justify = "space_between" }, {
        ui.label({ text = layout.label, fontSize = 14, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = selected and "Selected" or position, fontSize = 10, color = selected and "primary" or "on_surface_variant" }),
      }),
      ui.label({ text = layout.note, fontSize = 10, color = "on_surface_variant", maxLines = 2 }),
    }))
  end
  return cards
end

function render()
  local palette = findById(palettes, selectedPalette)
  local wallpaper = findById(wallpapers, selectedWallpaper)
  local layout = findById(layouts, selectedLayout)
  local preview = asset(wallpaper.preview)
  local previewInfo = preview ~= "" and noctalia.fileInfo(preview) or nil
  local previewOk = previewInfo ~= nil and not previewInfo.isDir and previewInfo.size > 0

  local header = ui.row({ align = "center", justify = "space_between" }, {
    ui.column({ gap = 2, align = "start" }, {
      ui.label({ text = "STUDIO", fontSize = 25, fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = "Compose the desktop without replacing it", fontSize = 11, color = "on_surface_variant" }),
    }),
    ui.button({ glyph = "close", variant = "ghost", tooltip = "Close STUDIO", onClick = "closePicker" }),
  })

  local hero = ui.row({ gap = 16, align = "stretch" }, {
    previewOk and ui.image({ path = preview, width = 432, height = 214, radius = 14, fit = "cover" })
      or ui.box({ width = 432, height = 214, radius = 14, fill = "primary/0.14" }, {
        ui.label({ text = "Preview unavailable", fontSize = 13, color = "on_surface_variant" }),
      }),
    ui.column({ gap = 8, padding = 2, flexGrow = 1, align = "start" }, {
      ui.label({ text = "Current mix", fontSize = 12, fontWeight = "bold", color = "primary" }),
      ui.label({ text = "Palette  ·  " .. palette.label, fontSize = 14, color = "on_surface" }),
      ui.label({ text = "Wallpaper  ·  " .. wallpaper.label, fontSize = 14, color = "on_surface" }),
      ui.label({ text = "Arrangement  ·  " .. layout.label, fontSize = 14, color = "on_surface" }),
      ui.label({ text = "Only the selected category is written by its action. The mix applies all three.", fontSize = 10, color = "on_surface_variant", maxLines = 3 }),
      ui.button({ text = applying and "Applying…" or "Apply selected mix", controlSize = "md", variant = "primary", enabled = not applying, onClick = "applyMix" }),
    }),
  })

  local paletteSection = ui.column({ gap = 8, align = "start" }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2, align = "start" }, {
        ui.label({ text = "Palette", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "A color decision only · wallpaper and layout stay untouched", fontSize = 10, color = "on_surface_variant" }),
      }),
      ui.button({ text = "Apply palette", controlSize = "sm", variant = "ghost", enabled = not applying, onClick = "applyPalette" }),
    }),
    ui.row({ gap = 8, align = "start" }, paletteCards()),
  })

  local wallpaperSection = ui.column({ gap = 8, align = "start" }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2, align = "start" }, {
        ui.label({ text = "Wallpaper", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "A visual field decision · selected outputs are applied safely", fontSize = 10, color = "on_surface_variant" }),
      }),
      ui.button({ text = "Apply wallpaper", controlSize = "sm", variant = "ghost", enabled = not applying, onClick = "applyWallpaper" }),
    }),
    ui.row({ gap = 8, align = "start" }, wallpaperCards()),
  })

  local layoutSection = ui.column({ gap = 8, align = "start" }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2, align = "start" }, {
        ui.label({ text = "Arrangement", fontSize = 14, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "Bar and dock geometry only · favorites and widgets are preserved", fontSize = 10, color = "on_surface_variant" }),
      }),
      ui.button({ text = "Apply arrangement", controlSize = "sm", variant = "ghost", enabled = not applying, onClick = "applyLayout" }),
    }),
    ui.row({ gap = 8, align = "start" }, layoutCards()),
  })

  panel.render(ui.column({ gap = 12, padding = 20, width = 900, fill = "surface", radius = 18, border = "outline_variant/0.55", borderWidth = 1 }, {
    header,
    hero,
    ui.separator({ color = "outline_variant/0.48", spacing = 2 }),
    paletteSection,
    ui.separator({ color = "outline_variant/0.48", spacing = 2 }),
    wallpaperSection,
    ui.separator({ color = "outline_variant/0.48", spacing = 2 }),
    layoutSection,
    ui.separator({ color = "outline_variant/0.48", spacing = 2 }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = statusText, fontSize = 10, color = applying and "primary" or "on_surface_variant", maxWidth = 520, maxLines = 2 }),
      ui.row({ gap = 6 }, {
        ui.button({ text = "Undo last", controlSize = "sm", variant = "ghost", enabled = not applying and lastRollback ~= nil, onClick = "undoLast" }),
        ui.button({ text = "Edit widgets", controlSize = "sm", variant = "ghost", enabled = not applying, onClick = "openWidgetEditor" }),
        ui.button({ text = "Settings", controlSize = "sm", variant = "ghost", enabled = not applying, onClick = function() noctalia.openSettings() end }),
      }),
    }),
  }))
end

function onOpen(_context)
  refreshState()
  render()
end

function onIpc(event, payload)
  if event == "apply" then
    applySelected("mix")
  elseif event == "undo" then
    undoLast()
  end
end

function onConfigChanged()
  activeMode = noctalia.getSetting("theme.mode") or activeMode
  activePalette = noctalia.getSetting("theme.custom_palette") or activePalette
  activeSource = noctalia.getSetting("theme.source") or activeSource
  if not applying then render() end
end
