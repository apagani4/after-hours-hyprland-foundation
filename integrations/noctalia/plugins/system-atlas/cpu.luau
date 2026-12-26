local contract = require("./widget_contract.luau")

local function safe(value)
  return type(value) == "number" and value == value and value or nil
end

local function render()
  noctalia.setUpdateInterval(2000)
  local stats = noctalia.systemStats()
  local value = stats and stats.cpu and safe(stats.cpu.usagePercent)
  if value == nil then
    contract.setVisible(false)
    desktopWidget.render(ui.label({ text = noctalia.tr("atlas.sensor_unavailable"),
      fontSize = 11, color = "on_surface_variant" }))
    return
  end
  value = math.max(0, math.min(100, value))
  contract.setVisible(true)
  desktopWidget.render(ui.column(contract.merge({ gap = 5, align = "stretch" }), {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "cpu", size = 17, color = "primary" }),
      ui.label({ text = noctalia.tr("atlas.cpu"), fontSize = 11,
        color = "on_surface_variant", flexGrow = 1 }),
      ui.label({ text = string.format("%.0f%%", value), fontSize = 16,
        fontWeight = "bold", color = "on_surface" }),
    }),
    ui.progress({ progress = value / 100, fill = "primary",
      track = "outline_variant/0.4", radius = 3, height = 4 }),
  }))
end

function update() render() end
render()
