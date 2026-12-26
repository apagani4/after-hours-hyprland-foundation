local contract = require("./widget_contract.luau")

local function safe(value)
  return type(value) == "number" and value == value and value or nil
end

local function amount(value)
  value = safe(value)
  if value == nil then return noctalia.tr("atlas.sensor_unavailable") end
  if value >= 1024 then return string.format("%.1f GB", value / 1024) end
  return string.format("%.0f MB", value)
end

local function render()
  noctalia.setUpdateInterval(2000)
  local stats = noctalia.systemStats()
  local ram = stats and stats.ram
  local used, total, percent = ram and safe(ram.usedMb), ram and safe(ram.totalMb),
    ram and safe(ram.usagePercent)
  if used == nil or total == nil or total <= 0 or percent == nil then
    contract.setVisible(false)
    desktopWidget.render(ui.label({ text = noctalia.tr("atlas.sensor_unavailable"),
      fontSize = 11, color = "on_surface_variant" }))
    return
  end
  percent = math.max(0, math.min(100, percent))
  contract.setVisible(true)
  desktopWidget.render(ui.column(contract.merge({ gap = 5, align = "stretch" }), {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "memory", size = 17, color = "secondary" }),
      ui.label({ text = noctalia.tr("atlas.memory"), fontSize = 11,
        color = "on_surface_variant", flexGrow = 1 }),
      ui.label({ text = amount(used), fontSize = 16, fontWeight = "bold" }),
    }),
    ui.progress({ progress = percent / 100, fill = "secondary",
      track = "outline_variant/0.4", radius = 3, height = 4 }),
    ui.label({ text = noctalia.tr("atlas.of") .. " " .. amount(total), fontSize = 10,
      color = "on_surface_variant", textAlign = "end" }),
  }))
end

function update() render() end
render()
