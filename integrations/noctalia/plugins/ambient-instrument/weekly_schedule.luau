local contract = require("./widget_contract.luau")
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
  table.sort(blocks, function(a, b)
    if a.day ~= b.day then return a.day < b.day end
    return a.start < b.start
  end)
  contract.setVisible(#blocks > 0)
  local rows = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "calendar-time", size = 17, color = "primary" }),
      ui.label({ text = tr("schedule_title"), fontSize = 13, fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "edit", tooltip = tr("edit_schedule"), variant = "ghost", controlSize = "sm",
        onClick = function() noctalia.togglePanel("after-hours/ambient-instrument:weekly_schedule_panel") end }),
    }),
  }
  if #blocks == 0 then
    table.insert(rows, ui.label({ text = tr("no_schedule"), fontSize = 11,
      color = "on_surface_variant", maxLines = 2 }))
  else
    local day = tonumber(noctalia.formatTime("%u")) or 1
    local todayTime = noctalia.formatTime("%H:%M")
    table.sort(blocks, function(a, b)
      local rankA = (a.day - day + 7) % 7
      local rankB = (b.day - day + 7) % 7
      if rankA == 0 and a.finish <= todayTime then rankA = 7 end
      if rankB == 0 and b.finish <= todayTime then rankB = 7 end
      if rankA ~= rankB then return rankA < rankB end
      return a.start < b.start
    end)
    for index = 1, math.min(4, #blocks) do
      local item = blocks[index]
      table.insert(rows, ui.column({ gap = 1, align = "stretch" }, {
        ui.label({ text = tr("day_" .. tostring(item.day)) .. " · " .. item.start .. "–" .. item.finish,
          fontSize = 10, color = "primary", maxLines = 1 }),
        ui.label({ text = item.title, fontSize = 11, color = "on_surface", maxLines = 2 }),
      }))
    end
  end
  desktopWidget.render(ui.column(contract.merge({ gap = 6, align = "stretch" }), rows))
end

update()
