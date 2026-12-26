local contract = require("./widget_contract.luau")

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
  if rx == nil and tx == nil then
    contract.setVisible(false)
    desktopWidget.render(ui.row(contract.merge({ gap = 8 }), {
      ui.glyph({ name = "network", size = 17, color = "primary" }),
      ui.label({ text = noctalia.tr("atlas.network_unavailable"), fontSize = 11,
        color = "on_surface_variant", maxLines = 2 }),
    }))
    return
  end

  local rows = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "network", size = 17, color = "primary" }),
      ui.label({ text = noctalia.tr("atlas.network"), fontSize = 11,
        color = "on_surface_variant", flexGrow = 1 }),
      ui.label({ text = (rx or "—") .. " ↓", fontSize = 10, color = "on_surface", maxLines = 1 }),
      ui.label({ text = (tx or "—") .. " ↑", fontSize = 10, color = "on_surface", maxLines = 1 }),
    }),
  }
  local interfaces, names = net.interfaces or {}, {}
  for name in pairs(interfaces) do table.insert(names, name) end
  table.sort(names)
  for index = 1, math.min(4, #names) do
    local name, item = names[index], interfaces[names[index]]
    local down, up = rate(item.rxBytesPerSec), rate(item.txBytesPerSec)
    if down ~= nil or up ~= nil then
      table.insert(rows, ui.row({ gap = 8, align = "center" }, {
        ui.label({ text = name, fontSize = 10, color = "on_surface_variant", flexGrow = 1, maxLines = 1 }),
        ui.label({ text = down or "—", fontSize = 10, color = "on_surface", maxLines = 1 }),
        ui.label({ text = up or "—", fontSize = 10, color = "on_surface", maxLines = 1 }),
      }))
    end
  end
  contract.setVisible(true)
  desktopWidget.render(ui.column(contract.merge({ gap = 6, align = "stretch" }), rows))
end

function update() render() end
render()
