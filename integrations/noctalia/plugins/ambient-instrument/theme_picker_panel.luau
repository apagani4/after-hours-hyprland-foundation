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
    id = "viaduct",
    label = "Viaduct",
    note = "Gouache at dusk",
    palette = "Viaduct",
    mode = "dark",
    left = "viaduct.jpg",
    right = "viaduct.jpg",
    single = "viaduct.jpg",
    preview = "viaduct.jpg",
    swatches = { "#182A2B", "#9BBFB6", "#E8B782" },
  },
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

  local evidence = noctalia.getConfig("viaduct_preview") or ""
  local evidenceInfo = evidence ~= "" and noctalia.fileInfo(evidence) or nil
  local useEvidence = selectedTheme.id == "viaduct" and evidenceInfo ~= nil
    and not evidenceInfo.isDir and evidenceInfo.size > 0
  local hero = ui.image({
    path = useEvidence and evidence or asset(selectedTheme.preview),
    width = 710, height = 340, radius = 8, fit = "contain",
  })

  local cards = {}
  for index, theme in ipairs(themes) do
    local selected = themeIsActive(theme)
    local swatches = {}
    for _, color in ipairs(theme.swatches) do
      table.insert(swatches, ui.box({ width = 18, height = 4, fill = color, radius = 2 }))
    end
    table.insert(cards, ui.column({
      key = theme.id, gap = 6, padding = 6, width = 132,
      fill = selected and "surface_container" or "surface",
      radius = 8,
    }, {
      ui.image({ path = asset(theme.single), width = 120, height = 62, radius = 5, fit = "cover" }),
      ui.label({ text = theme.label, fontSize = 14, fontWeight = "bold", color = "on_surface" }),
      ui.row({ gap = 3 }, swatches),
      ui.button({ text = applying and "…" or (selected and "Active" or "Apply"),
        controlSize = "sm", variant = selected and "secondary" or "ghost",
        enabled = not applying and not selected, tooltip = "Apply palette and wallpaper",
        onClick = function() applyTheme(index) end }),
    }))
  end

  panel.render(ui.column({ gap = 13, padding = 20, fill = "surface", radius = 14, border = "outline_variant/0.55", borderWidth = 1 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = "STUDIO", fontSize = 24, fontWeight = "bold", color = "on_surface" }),
      ui.button({ glyph = "close", variant = "ghost", tooltip = "Close", onClick = "closePicker" }),
    }),
    hero,
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 2, align = "start" }, {
        ui.label({ text = selectedTheme.label, fontSize = 18, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = useEvidence and "Desktop preview · saved layout" or selectedTheme.note, fontSize = 11, color = "on_surface_variant" }),
      }),
      ui.label({ text = "Palette + wallpaper", fontSize = 12, color = "on_surface_variant" }),
    }),
    ui.row({ gap = 8, align = "start" }, cards),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = statusText, fontSize = 11, color = applying and "primary" or "on_surface_variant", maxWidth = 415, maxLines = 2 }),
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
