local PATH = "/"

local function number(value)
  return type(value) == "number" and value == value and value or nil
end

local function gib(bytes)
  return string.format("%.1f GB", bytes / (1024 * 1024 * 1024))
end

local function render()
  noctalia.setUpdateInterval(15000)
  local disk = noctalia.diskStats(PATH)
  local usage = disk and number(disk.usagePercent)
  local total = disk and number(disk.totalBytes)
  local free = disk and number(disk.availableBytes)
  if usage == nil or total == nil or total <= 0 or free == nil then
    desktopWidget.render(ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "device-floppy", size = 17, color = "tertiary" }),
      ui.label({ text = noctalia.tr("atlas.storage_unavailable"), fontSize = 11,
        color = "on_surface_variant", maxLines = 2 }),
    }))
    return
  end
  usage = math.max(0, math.min(100, usage))
  desktopWidget.render(ui.column({ gap = 5, align = "stretch" }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "device-floppy", size = 17, color = "tertiary" }),
      ui.label({ text = noctalia.tr("atlas.storage"), fontSize = 11,
        color = "on_surface_variant", flexGrow = 1 }),
      ui.label({ text = string.format("%.0f%%", usage), fontSize = 16, fontWeight = "bold" }),
    }),
    ui.progress({ progress = usage / 100, fill = "tertiary",
      track = "outline_variant/0.4", radius = 3, height = 4 }),
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = gib(total - free) .. " " .. noctalia.tr("atlas.used"),
        fontSize = 10, color = "on_surface_variant" }),
      ui.label({ text = gib(free) .. " " .. noctalia.tr("atlas.free"),
        fontSize = 10, color = "on_surface_variant" }),
    }),
  }))
end

function update() render() end
render()
