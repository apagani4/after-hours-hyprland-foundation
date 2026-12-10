-- Original After Hours appearance picker for Noctalia 5.6.
-- It changes only palette, shell mode and wallpaper. Native Settings remains
-- responsible for layout, widgets, favorites and the rest of the shell.

local root = noctalia.getConfig("asset_root") or ""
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

local function tomlString(value)
  local text = tostring(value):gsub("\\", "\\\\"):gsub('"', '\\"')
  return '"' .. text .. '"'
end

local function applyConfig(theme, key, value, nextStep)
  -- Values come from the fixed theme table and are passed as argv, never
  -- interpolated into a shell command.
  noctalia.runAsync({ "noctalia", "msg", "config-set", key, tomlString(value) }, function(result)
    if result.exitCode ~= 0 then
      noctalia.notifyError("Theme not applied", result.stderr ~= "" and result.stderr or ("Could not set " .. key))
      return
    end
    if nextStep ~= nil then nextStep() end
  end)
end

local function applyWallpapers(theme, done)
  local outputs = noctalia.outputs()
  table.sort(outputs, function(a, b) return a.x < b.x end)
  if #outputs == 0 then
    noctalia.notifyError("Theme not applied", "No active output was available for the wallpaper.")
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
      noctalia.runAsync({ "noctalia", "msg", "wallpaper-set", output.name, path }, function(result)
        if result.exitCode ~= 0 then failed = true end
        pending = pending - 1
        if pending == 0 then
          if failed then
            noctalia.notifyError("Theme not applied", "The wallpaper could not be applied; the existing palette was preserved.")
          else
            done()
          end
        end
      end)
    end
  end
  if pending == 0 and failed then
    noctalia.notifyError("Theme not applied", "The wallpaper could not be resolved; the existing palette was preserved.")
  end
end

function applyTheme(index)
  local theme = themes[index]
  if theme == nil then return end
  applyWallpapers(theme, function()
    applyConfig(theme, "theme.mode", theme.mode, function()
      applyConfig(theme, "theme.source", "custom", function()
        applyConfig(theme, "theme.custom_palette", theme.palette, function()
          noctalia.notify("Appearance changed", theme.label .. " is active. Layout and widgets were preserved.")
          render()
        end)
      end)
    end)
  end)
end

function closePicker()
  panel.close()
end

function render()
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
    table.insert(cards, ui.column({
      key = theme.id,
      gap = 8,
      padding = 12,
      width = 248,
      fill = "surface_container/0.86",
      radius = 18,
      border = "outline_variant/0.45",
      borderWidth = 1,
    }, {
      visual,
      ui.row({ align = "center", justify = "space_between" }, {
        ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
          ui.label({ text = theme.label, fontSize = 15, fontWeight = "bold", color = "on_surface" }),
          ui.label({ text = theme.note, fontSize = 10, color = "on_surface_variant", maxWidth = 190, maxLines = 1 }),
        }),
        ui.button({ text = "Use", controlSize = "sm", variant = "primary", tooltip = "Apply appearance only", onClick = function() applyTheme(index) end }),
      }),
    }))
  end

  local rows = {}
  for index = 1, #cards, 2 do
    local row = { cards[index] }
    if cards[index + 1] ~= nil then table.insert(row, cards[index + 1]) end
    table.insert(rows, ui.row({ gap = 12, align = "start" }, row))
  end

  panel.render(ui.column({ gap = 16, padding = 20, fill = "surface_container/0.96", radius = 24, border = "outline_variant/0.5", borderWidth = 1 }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.column({ gap = 3, align = "start", flexGrow = 1 }, {
        ui.label({ text = "After Hours / Appearance", fontSize = 20, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "Choose a visual treatment without replacing your layout.", fontSize = 11, color = "on_surface_variant" }),
      }),
      ui.button({ glyph = "close", variant = "ghost", tooltip = "Close", onClick = "closePicker" }),
    }),
    ui.column({ gap = 12 }, rows),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = root == "" and "Preview art is not configured in this session." or "Wallpaper and palette only · Settings stays authoritative", fontSize = 10, color = "on_surface_variant", maxWidth = 430, maxLines = 2 }),
      ui.button({ text = "Settings", controlSize = "sm", variant = "ghost", onClick = function() noctalia.openSettings() end }),
    }),
  }))
end

function onOpen(context)
  render()
end
