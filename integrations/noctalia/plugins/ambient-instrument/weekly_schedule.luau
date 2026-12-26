local order = require("./schedule_order.luau")
local contract = require("./widget_contract.luau")
-- Keep Noctalia’s aspect-fit measurement independent of which records are visible.
local cardWidth, cardHeight = table.unpack(contract.grid.sizes["1x2"])
local store = require("./local_store.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end

local function validTime(value)
  if type(value) ~= "string" then return false end
  local hour, minute = value:match("^(%d%d):(%d%d)$")
  hour, minute = tonumber(hour), tonumber(minute)
  return hour ~= nil and minute ~= nil and hour < 24 and minute < 60
end

local function load()
  local data = store.load("weekly-schedule.json", {})
  local blocks = {}
  for _, item in ipairs(type(data.blocks) == "table" and data.blocks or {}) do
    if type(item) == "table" and type(item.day) == "number" and item.day >= 1 and item.day <= 7
        and validTime(item.start) and validTime(item.finish) and type(item.title) == "string" then
      table.insert(blocks, item)
    end
  end
  return blocks
end

function update()
  noctalia.setUpdateInterval(15000)
  local blocks = load()
  table.sort(blocks, order)
  contract.setVisible(#blocks > 0)
  local _, padding = contract.spacing()
  local textWidth = cardWidth - 2 * padding
  local rows = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "calendar-time", size = 17, color = "primary" }),
      ui.label({ text = tr("schedule_title"), fontSize = 13, fontWeight = "bold", minWidth = 140, maxLines = 1, flexGrow = 1 }),
      ui.button({ glyph = "edit", tooltip = tr("edit_schedule"), variant = "ghost", controlSize = "sm",
        onClick = function() noctalia.togglePanel("after-hours/ambient-instrument:weekly_schedule_panel") end }),
    }),
  }
  if #blocks == 0 then
    table.insert(rows, ui.label({ text = tr("no_schedule"), fontSize = 11,
      color = "on_surface_variant", maxWidth = textWidth, maxLines = 2 }))
  else
    for index = 1, math.min(4, #blocks) do
      local item = blocks[index]
      table.insert(rows, ui.column({ gap = 1, align = "stretch" }, {
        ui.label({ text = tr("day_" .. tostring(item.day)) .. " · " .. item.start .. "–" .. item.finish,
          fontSize = 12, color = "primary", maxLines = 1 }),
        ui.label({ text = item.title, fontSize = 11, color = "on_surface", maxWidth = textWidth, maxLines = 1 }),
      }))
    end
  end
  desktopWidget.render(ui.column(contract.merge({ gap = 6, width = cardWidth, height = cardHeight, align = "stretch" }), rows))
end

update()
