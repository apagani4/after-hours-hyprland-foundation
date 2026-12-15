local function number(value)
  return type(value) == "number" and value == value and value or nil
end

local function rate(value)
  value = number(value)
  if value == nil then return nil end
  if value >= 1024 * 1024 then return string.format("%.1f MB/s", value / (1024 * 1024)) end
  if value >= 1024 then return string.format("%.0f KB/s", value / 1024) end
  return string.format("%.0f B/s", value)
end

local function render()
  noctalia.setUpdateInterval(2000)
  local stats = noctalia.systemStats()
  local net = stats and stats.net
  local rx, tx = net and rate(net.rxBytesPerSec), net and rate(net.txBytesPerSec)
  if rx == nil or tx == nil then
    desktopWidget.render(ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "network", size = 17, color = "primary" }),
      ui.label({ text = noctalia.tr("atlas.network_unavailable"), fontSize = 11,
        color = "on_surface_variant", maxLines = 2 }),
    }))
    return
  end
  desktopWidget.render(ui.column({ gap = 5, align = "stretch" }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "network", size = 17, color = "primary" }),
      ui.label({ text = noctalia.tr("atlas.network"), fontSize = 11,
        color = "on_surface_variant", flexGrow = 1 }),
    }),
    ui.row({ gap = 14, align = "center" }, {
      ui.row({ gap = 5, align = "center", flexGrow = 1 }, {
        ui.glyph({ name = "arrow-down", size = 14, color = "secondary" }),
        ui.label({ text = rx, fontSize = 12, fontWeight = "medium", color = "on_surface" }),
      }),
      ui.row({ gap = 5, align = "center", flexGrow = 1 }, {
        ui.glyph({ name = "arrow-up", size = 14, color = "tertiary" }),
        ui.label({ text = tx, fontSize = 12, fontWeight = "medium", color = "on_surface" }),
      }),
    }),
  }))
end

function update() render() end
render()
