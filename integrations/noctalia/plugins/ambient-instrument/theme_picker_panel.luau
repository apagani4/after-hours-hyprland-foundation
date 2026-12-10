-- After Hours visual studio for Noctalia 5.6.
--
-- The panel owns only appearance: wallpaper, theme mode and custom palette.
-- Layout, widgets, favorites and Settings remain native Noctalia state. Theme
-- changes are applied wallpaper-first and rolled back if a later operation
-- fails, so a half-applied appearance is not silently left behind.

local root = noctalia.getConfig("asset_root") or ""
local activeMode = noctalia.getSetting("theme.mode") or ""
local activePalette = noctalia.getSetting("theme.custom_palette") or ""
local activeSource = noctalia.getSetting("theme.source") or "custom"
local applying = false
local statusText = "Appearance only · layout and widgets stay yours"

local themes = {
  {
    id = "observatory",
    label = "Observatory",
    note = "Night geography / quiet focus",
    palette = "Observatory",
    mode = "dark",
    left = "observatory-left.jpg",
    right = "observatory-right.jpg",
    single = "observatory-single.jpg",
    preview = "previews/observatory-composition.svg",
    swatches = { "#111A32", "#314B73", "#D7B56D" },
  },
  {
    id = "paper",
    label = "Paper",
    note = "Light surface / clear work",
    palette = "Paper",
    mode = "light",
    left = "paper-left.svg",
    right = "paper-right.svg",
    single = "paper-left.svg",
    preview = "previews/paper-composition.svg",
    swatches = { "#F6F0E7", "#8E6758", "#284B63" },
  },
  {
    id = "atelier",
    label = "Atelier",
    note = "Ink and pigment / warm depth",
    palette = "Atelier",
    mode = "dark",
    left = "atelier-left.svg",
    right = "atelier-right.svg",
    single = "atelier-left.svg",
    preview = "previews/atelier-composition.svg",
    swatches = { "#17151E", "#C47E5A", "#E6C07B" },
  },
  {
    id = "tidal",
    label = "Tidal",
    note = "Blue hour / low contrast",
    palette = "Tidal",
    mode = "dark",
    left = "tidal-left.svg",
    right = "tidal-right.svg",
    single = "tidal-left.svg",
    preview = "previews/tidal-composition.svg",
    swatches = { "#101A27", "#3C7A8F", "#B6D7D1" },
  },
}

local function asset(name)
  if root == "" then return "" end
  return noctalia.expandPath(root .. "/" .. name)
end

local function validAsset(path)
  return path ~= "" and path ~= nil
end

local function run(args, done)
  noctalia.runAsync(args, function(result)
    if result.exitCode ~= 0 then
      done(false, result.stderr ~= "" and result.stderr or "Noctalia rejected the appearance change.")
      return
    end
    done(true, result.stdout or "")
  end)
end

local function outputList()
  local outputs = noctalia.outputs()
  table.sort(outputs, function(a, b) return a.x < b.x end)
  return outputs
end

local function snapshot()
  local state = {
    mode = activeMode,
    source = activeSource,
    palette = activePalette,
    wallpapers = {},
  }
  for _, output in ipairs(outputList()) do
    state.wallpapers[output.name] = noctalia.wallpaperPath(output.name)
  end
  return state
end

local function restoreWallpapers(state, names, index, done)
  if index > #names then
    done(true)
    return
  end
  local name = names[index]
  local path = state.wallpapers[name]
  if path == nil or path == "" then
    restoreWallpapers(state, names, index + 1, done)
    return
  end
  run({ "noctalia", "msg", "wallpaper-set", name, path }, function(ok)
    if not ok then
      done(false)
      return
    end
    restoreWallpapers(state, names, index + 1, done)
  end)
end

local function restoreState(state, done)
  local names = {}
  for name in pairs(state.wallpapers) do table.insert(names, name) end
  table.sort(names)
  restoreWallpapers(state, names, 1, function(wallpapersOk)
    if not wallpapersOk then
      done(false)
      return
    end
    local mode = state.mode
    local source = state.source
    local palette = state.palette
    if mode == "" or source == "" or palette == "" then
      done(true)
      return
    end
    run({ "noctalia", "msg", "theme-mode-set", mode }, function(modeOk)
      if not modeOk then done(false); return end
      run({ "noctalia", "msg", "color-scheme-set", source, palette }, done)
    end)
  end)
end

local function failAndRollback(state, detail)
  statusText = "Restoring the previous appearance…"
  render()
  restoreState(state, function(restored)
    applying = false
    if restored then
      statusText = "Nothing was changed · the previous appearance was restored"
    else
      statusText = "Recovery was incomplete · open Settings to inspect the appearance"
    end
    noctalia.notifyError("Appearance not applied", detail .. (restored and " Previous appearance restored." or " Check Settings before trying again."))
    render()
  end)
end

local function applyWallpapers(theme, done)
  local outputs = outputList()
  if #outputs == 0 then
    done(false, "No active output was available for the wallpaper.")
    return
  end
  local pending = #outputs
  local failed = false
  for index, output in ipairs(outputs) do
    local filename = #outputs == 1 and theme.single or (index == 1 and theme.left or theme.right)
    local path = asset(filename)
    if not validAsset(path) then
      failed = true
      pending = pending - 1
    else
      -- Fixed repository-owned paths are passed as argv; no shell is involved.
      run({ "noctalia", "msg", "wallpaper-set", output.name, path }, function(ok)
        if not ok then failed = true end
        pending = pending - 1
        if pending == 0 then
          done(not failed, failed and "The wallpaper could not be applied." or nil)
        end
      end)
    end
  end
  if pending == 0 and failed then done(false, "The wallpaper could not be resolved.") end
end

local function themeIsActive(theme)
  return activePalette == theme.palette and activeMode == theme.mode and activeSource == "custom"
end

function applyTheme(index)
  if applying then return end
  local theme = themes[index]
  if theme == nil or themeIsActive(theme) then return end
  applying = true
  statusText = "Applying wallpaper and palette…"
  render()
  local previous = snapshot()
  applyWallpapers(theme, function(wallpapersOk, wallpaperError)
    if not wallpapersOk then
      failAndRollback(previous, wallpaperError or "The wallpaper could not be applied.")
      return
    end
    run({ "noctalia", "msg", "theme-mode-set", theme.mode }, function(modeOk, modeError)
      if not modeOk then failAndRollback(previous, modeError); return end
      run({ "noctalia", "msg", "color-scheme-set", "custom", theme.palette }, function(paletteOk, paletteError)
        if not paletteOk then failAndRollback(previous, paletteError); return end
        activeMode = theme.mode
        activePalette = theme.palette
        activeSource = "custom"
        applying = false
        statusText = "Appearance applied · layout and widgets were preserved"
        noctalia.notify("Appearance changed", theme.label .. " is active.")
        render()
      end)
    end)
  end)
end

function closePicker()
  panel.close()
end

function openWidgetEditor()
  noctalia.runAsync({ "noctalia", "msg", "desktop-widgets-edit" })
  panel.close()
end

function render()
  local selectedTheme = themes[1]
  for _, theme in ipairs(themes) do
    if themeIsActive(theme) then selectedTheme = theme end
  end

  local hero = validAsset(asset(selectedTheme.preview))
    and ui.image({ path = asset(selectedTheme.preview), width = 704, height = 184, radius = 18, fit = "cover" })
    or ui.image({ path = asset(selectedTheme.single), width = 704, height = 184, radius = 18, fit = "cover" })

  local cards = {}
  for index, theme in ipairs(themes) do
    local preview = asset(theme.single)
    local swatches = {}
    for _, color in ipairs(theme.swatches) do
      table.insert(swatches, ui.box({ width = 15, height = 15, fill = color, radius = 8 }))
    end
    local visual = validAsset(preview)
      and ui.image({ path = preview, width = 220, height = 104, radius = 14, fit = "cover" })
      or ui.row({ gap = 6 }, swatches)
    local selected = themeIsActive(theme)
    table.insert(cards, ui.column({
      key = theme.id,
      gap = 8,
      padding = 12,
      width = 336,
      fill = selected and "primary_container/0.70" or "surface_container/0.86",
      radius = 18,
      border = selected and "primary" or "outline_variant/0.45",
      borderWidth = selected and 2 or 1,
    }, {
      ui.row({ align = "center", justify = "space_between" }, {
        ui.label({ text = selected and "ACTIVE" or "STYLE", fontSize = 9, fontWeight = "bold", color = selected and "on_primary_container" or "on_surface_variant" }),
        ui.row({ gap = 5 }, swatches),
      }),
      ui.row({ gap = 9, align = "center" }, {
        ui.label({ text = "WALLPAPER", fontSize = 8, fontWeight = "bold", color = "on_surface_variant" }),
        visual,
      }),
      ui.row({ align = "center", justify = "space_between" }, {
        ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
          ui.label({ text = theme.label, fontSize = 15, fontWeight = "bold", color = "on_surface" }),
          ui.label({ text = theme.note, fontSize = 10, color = "on_surface_variant", maxWidth = 250, maxLines = 1 }),
        }),
        ui.button({ text = applying and "…" or (selected and "Active" or "Use"), controlSize = "sm", variant = selected and "secondary" or "primary", enabled = not applying and not selected, tooltip = "Apply appearance only", onClick = function() applyTheme(index) end }),
      }),
    }))
  end

  local rows = {}
  for index = 1, #cards, 2 do
    local row = { cards[index] }
    if cards[index + 1] ~= nil then table.insert(row, cards[index + 1]) end
    table.insert(rows, ui.row({ gap = 12, align = "start" }, row))
  end

  panel.render(ui.column({ gap = 16, padding = 22, fill = "surface_container/0.97", radius = 26, border = "outline_variant/0.5", borderWidth = 1 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 3, align = "start", flexGrow = 1 }, {
        ui.label({ text = "STUDIO / Appearance", fontSize = 22, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "Choose the atmosphere; keep your layout, widgets and favorites.", fontSize = 12, color = "on_surface_variant" }),
      }),
      ui.button({ glyph = "close", variant = "ghost", tooltip = "Close", onClick = "closePicker" }),
    }),
    ui.column({ gap = 8, padding = 10, fill = "surface/0.55", radius = 20, border = "outline_variant/0.35", borderWidth = 1 }, {
      hero,
      ui.row({ gap = 10, align = "center" }, {
        ui.glyph({ name = "palette", size = 18, color = "primary" }),
        ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
          ui.label({ text = selectedTheme.label .. " · composition preview", fontSize = 13, fontWeight = "bold", color = "on_surface" }),
          ui.label({ text = "Appearance changes only; widgets, layout and favorites remain yours.", fontSize = 10, color = "on_surface_variant" }),
        }),
      }),
    }),
    ui.label({ text = "Choose a direction", fontSize = 11, fontWeight = "bold", color = "on_surface_variant" }),
    ui.column({ gap = 12 }, rows),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = statusText, fontSize = 10, color = applying and "primary" or "on_surface_variant", maxWidth = 390, maxLines = 2 }),
      ui.row({ gap = 8 }, {
        ui.button({ text = "Edit widgets", controlSize = "sm", variant = "ghost", enabled = not applying, onClick = "openWidgetEditor" }),
        ui.button({ text = "Settings", controlSize = "sm", variant = "ghost", enabled = not applying, onClick = function() noctalia.openSettings() end }),
      }),
    }),
  }))
end

function onOpen(context)
  render()
end

function onIpc(event, payload)
  -- The same bounded action is useful for deterministic integration tests and
  -- keeps the button path and the diagnostic path on one implementation.
  if event == "apply" then
    applyTheme(tonumber(payload) or 0)
  end
end

function onConfigChanged()
  activeMode = noctalia.getSetting("theme.mode") or activeMode
  activePalette = noctalia.getSetting("theme.custom_palette") or activePalette
  activeSource = noctalia.getSetting("theme.source") or activeSource
  render()
end
