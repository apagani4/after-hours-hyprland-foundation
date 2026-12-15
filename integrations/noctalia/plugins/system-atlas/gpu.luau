local requested = false

local function number(value)
  return type(value) == "number" and value == value and value or nil
end

local function gib(bytes)
  if bytes == nil then return nil end
  return string.format("%.1f GB", bytes / (1024 * 1024 * 1024))
end

local function render()
  noctalia.setUpdateInterval(2000)
  if not requested then
    requested = noctalia.setGpuMonitoring(true) == true
  end
  local stats = noctalia.systemStats()
  local gpu = stats and stats.gpu
  if not gpu then
    desktopWidget.render(ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "device-desktop", size = 17, color = "secondary" }),
      ui.label({ text = noctalia.tr("atlas.gpu_unavailable"), fontSize = 11,
        color = "on_surface_variant", maxLines = 2 }),
    }))
    return
  end
  local usage, temperature = number(gpu.usagePercent), number(gpu.tempC)
  local used, total = number(gpu.vramUsedBytes), number(gpu.vramTotalBytes)
  local metrics = {}
  if usage ~= nil then
    usage = math.max(0, math.min(100, usage))
    table.insert(metrics, ui.column({ gap = 4, flexGrow = 1, align = "stretch" }, {
      ui.row({ align = "center", justify = "space_between" }, {
        ui.label({ text = noctalia.tr("atlas.load"), fontSize = 10, color = "on_surface_variant" }),
        ui.label({ text = string.format("%.0f%%", usage), fontSize = 13, fontWeight = "bold" }),
      }),
      ui.progress({ progress = usage / 100, fill = "secondary",
        track = "outline_variant/0.4", radius = 3, height = 4 }),
    }))
  end
  if temperature ~= nil then
    table.insert(metrics, ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
      ui.label({ text = noctalia.tr("atlas.temperature"), fontSize = 10, color = "on_surface_variant" }),
      ui.label({ text = string.format("%.0f°C", temperature), fontSize = 13, fontWeight = "bold" }),
    }))
  end
  if used ~= nil then
    local detail = gib(used)
    if total ~= nil and total > 0 then detail = detail .. " / " .. gib(total) end
    table.insert(metrics, ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
      ui.label({ text = noctalia.tr("atlas.vram"), fontSize = 10, color = "on_surface_variant" }),
      ui.label({ text = detail, fontSize = 12, fontWeight = "medium", maxLines = 1 }),
    }))
  end
  local children = {
    ui.row({ gap = 7, align = "center" }, {
      ui.glyph({ name = "device-desktop", size = 17, color = "secondary" }),
      ui.label({ text = noctalia.tr("atlas.gpu"), fontSize = 11,
        color = "on_surface_variant", flexGrow = 1 }),
    }),
  }
  if #metrics == 0 then
    table.insert(children, ui.label({ text = noctalia.tr("atlas.sensor_unavailable"),
      fontSize = 11, color = "on_surface_variant" }))
  else
    table.insert(children, ui.row({ gap = 12, align = "center" }, metrics))
  end
  desktopWidget.render(ui.column({ gap = 7, align = "stretch" }, children))
end

function update() render() end

function onExit()
  if requested then noctalia.setGpuMonitoring(false); requested = false end
end

render()
