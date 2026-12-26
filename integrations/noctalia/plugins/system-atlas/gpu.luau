local contract = require("./widget_contract.luau")
local requested = false

local function number(value)
  return type(value) == "number" and value == value and value or nil
end

local function gib(bytes)
  return string.format("%.1f GB", bytes / (1024 * 1024 * 1024))
end

local function render()
  noctalia.setUpdateInterval(2000)
  if not requested then
    requested = noctalia.setGpuMonitoring(true) == true
  end

  local stats = noctalia.systemStats()
  local gpu = stats and stats.gpu
  local usage = number(gpu and gpu.usagePercent)
  local temperature = number(gpu and gpu.tempC)
  local used = number(gpu and gpu.vramUsedBytes)
  local total = number(gpu and gpu.vramTotalBytes)
  if usage ~= nil then usage = math.max(0, math.min(100, usage)) end

  -- The native desktop-widget tile is commonly 210×100. Keep GPU data in a
  -- compact vertical hierarchy so optional probes do not overflow its width.
  local heading = {
    ui.glyph({ name = "device-desktop", size = 16, color = "secondary" }),
    ui.label({ text = noctalia.tr("atlas.gpu"), fontSize = 11,
      color = "on_surface_variant", flexGrow = 1, maxLines = 1 }),
  }
  if usage ~= nil then
    table.insert(heading, ui.label({ text = string.format("%.0f%%", usage),
      fontSize = 16, fontWeight = "bold" }))
  end

  local children = { ui.row({ gap = 7, align = "center" }, heading) }
  if usage ~= nil then
    table.insert(children, ui.progress({ progress = usage / 100, fill = "secondary",
      track = "outline_variant/0.4", radius = 3, height = 4 }))
  end

  local details = {}
  if used ~= nil then
    local vram = gib(used)
    if total ~= nil and total > 0 then vram = vram .. " / " .. gib(total) end
    table.insert(details, vram)
  end
  if temperature ~= nil then table.insert(details, string.format("%.0f°C", temperature)) end
  local detailText = #details > 0 and table.concat(details, " · ")
    or noctalia.tr(gpu and "atlas.sensor_unavailable" or "atlas.gpu_unavailable")
  contract.setVisible(usage ~= nil or temperature ~= nil or used ~= nil)
  table.insert(children, ui.label({ text = detailText, fontSize = 10,
    color = "on_surface_variant", maxLines = 1 }))

  desktopWidget.render(ui.column(contract.merge({ gap = 5, align = "stretch" }), children))
end

function update() render() end

function onExit()
  if requested then noctalia.setGpuMonitoring(false); requested = false end
end

render()
