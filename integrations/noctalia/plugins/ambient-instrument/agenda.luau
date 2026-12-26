local contract = require("./widget_contract.luau")
local store = require("./local_store.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end

local function clean(value, limit)
  if type(value) ~= "string" then return "" end
  value = value:gsub("[%z\1-\8\11\12\14-\31]", "")
  if #value > limit then value = value:sub(1, limit) end
  return value
end

local function eventTime(event)
  if event.allDay == true then return tr("all_day") end
  if type(event.startMs) ~= "number" then return tr("time_unknown") end
  return noctalia.formatTime("%a %d %b · %H:%M", math.floor(event.startMs / 1000))
end

function update()
  noctalia.setUpdateInterval(30000)
  local nativeEvents = noctalia.calendarEvents()
  local events = {}
  for _, event in ipairs(type(nativeEvents) == "table" and nativeEvents or {}) do
    table.insert(events, event)
  end
  local localAgenda = store.load("agenda.json", {})
  for _, event in ipairs(type(localAgenda.events) == "table" and localAgenda.events or {}) do
    if type(event) == "table" and type(event.start_ms) == "number"
        and type(event.end_ms) == "number" and event.end_ms >= event.start_ms then
      local title = clean(event.title, 120)
      if title ~= "" then
        table.insert(events, { title = title, startMs = event.start_ms,
          endMs = event.end_ms, allDay = event.all_day == true })
      end
    end
    if #events >= 128 then break end
  end
  local rows = {}
  if type(events) == "table" then
    local now = noctalia.nowMs()
    local upcoming = {}
    for _, event in ipairs(events) do
      if type(event) == "table" and type(event.title) == "string"
          and type(event.endMs) == "number" and event.endMs >= now then
        table.insert(upcoming, event)
      end
    end
    table.sort(upcoming, function(a, b) return (a.startMs or 0) < (b.startMs or 0) end)
    local count = contract.density() == "compact" and 3 or (contract.density() == "editorial" and 6 or 4)
    for index = 1, math.min(count, #upcoming) do
      local event = upcoming[index]
      table.insert(rows, ui.column({ gap = 2, align = "stretch" }, {
        ui.label({ text = eventTime(event), fontSize = 10, color = "primary", maxLines = 1 }),
        ui.label({ text = event.title, fontSize = 12, fontWeight = "medium",
          color = "on_surface", maxLines = 2 }),
      }))
    end
  end

  local hasEvents = #rows > 0
  contract.setVisible(hasEvents)
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "calendar-event", size = 17, color = "primary" }),
      ui.label({ text = tr("agenda_title"), fontSize = 13, fontWeight = "bold", flexGrow = 1 }),
    }),
  }
  if hasEvents then
    for _, row in ipairs(rows) do table.insert(children, row) end
  else
    local message = type(nativeEvents) == "table" and tr("no_events") or tr("calendar_not_synced")
    table.insert(children, ui.label({ text = message, fontSize = 11,
      color = "on_surface_variant", maxLines = 2 }))
  end
  desktopWidget.render(ui.column(contract.merge({ gap = 7, align = "stretch" }), children))
end

update()
