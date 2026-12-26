local order = require("./schedule_order.luau")
local store = require("./local_store.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end
local blocks, day, startTime, endTime, title, notice, generation = {}, 1, "09:00", "10:00", "", nil, 0

local function clean(value, limit)
  if type(value) ~= "string" then return "" end
  value = value:gsub("[%z\1-\8\11\12\14-\31]", "")
  if #value > limit then value = value:sub(1, limit) end
  return value
end

local function validTime(value)
  if type(value) ~= "string" then return false end
  local hour, minute = value:match("^(%d%d):(%d%d)$")
  hour, minute = tonumber(hour), tonumber(minute)
  return hour ~= nil and minute ~= nil and hour < 24 and minute < 60
end

local function timeValue(value)
  local hour, minute = value:match("^(%d%d):(%d%d)$")
  return tonumber(hour) * 60 + tonumber(minute)
end

local function load()
  local data = store.load("weekly-schedule.json", {})
  blocks = {}
  for _, item in ipairs(type(data.blocks) == "table" and data.blocks or {}) do
    if type(item) == "table" and type(item.day) == "number" and item.day >= 1 and item.day <= 7
        and type(item.start) == "string" and type(item.finish) == "string"
        and validTime(item.start) and validTime(item.finish) and timeValue(item.finish) > timeValue(item.start)
        and type(item.title) == "string" then
      table.insert(blocks, { id = clean(item.id, 48), day = item.day, start = item.start,
        finish = item.finish, title = clean(item.title, 80) })
    end
    if #blocks >= 32 then break end
  end
end

local function save()
  if store.save("weekly-schedule.json", { version = 1, blocks = blocks }) then
    notice = nil
    return true
  end
  notice = tr("save_failed")
  return false
end

local function addBlock()
  local cleanTitle = clean(title, 80):match("^%s*(.-)%s*$")
  if #blocks >= 32 or cleanTitle == "" or not validTime(startTime) or not validTime(endTime)
      or timeValue(endTime) <= timeValue(startTime) then
    notice = tr("schedule_invalid")
    render()
    return
  end
  table.insert(blocks, { id = tostring(math.floor(noctalia.nowMs())) .. "-" .. tostring(#blocks + 1),
    day = day, start = startTime, finish = endTime, title = cleanTitle })
  title = ""
  generation += 1
  save()
  render()
end

local function deleteBlock(id)
  for index, item in ipairs(blocks) do
    if item.id == id then table.remove(blocks, index); break end
  end
  save()
  render()
end

function render()
  local days = {}
  for index = 1, 7 do table.insert(days, tr("day_" .. tostring(index))) end
  table.sort(blocks, order)
  local rows = {}
  for _, item in ipairs(blocks) do
    table.insert(rows, ui.row({ key = "schedule:" .. item.id, gap = 7, align = "center" }, {
      ui.column({ gap = 1, flexGrow = 1, align = "stretch" }, {
        ui.label({ text = tr("day_" .. tostring(item.day)) .. " · " .. item.start .. "–" .. item.finish,
          fontSize = 10, color = "primary", maxLines = 1 }),
        ui.label({ text = item.title, fontSize = 11, color = "on_surface", maxWidth = 560, maxLines = 2 }),
      }),
      ui.button({ glyph = "trash", tooltip = tr("delete_block"), variant = "ghost", controlSize = "sm",
        onClick = function() deleteBlock(item.id) end }),
    }))
  end
  panel.render(ui.column({ gap = 8, padding = 16, fill = "surface", radius = 12, align = "stretch" }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.label({ text = tr("schedule_title"), fontSize = 18, fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "close", tooltip = tr("close"), variant = "ghost", controlSize = "sm",
        onClick = function() panel.close() end }),
    }),
    ui.label({ text = tr("schedule_editor_note"), fontSize = 11, color = "on_surface_variant", maxLines = 2 }),
    ui.select({ key = "schedule-day", options = days, selectedIndex = day - 1,
      controlSize = "sm", onChange = function(value) day = (tonumber(value) or 0) + 1 end }),
    ui.row({ gap = 7, align = "center" }, {
      ui.input({ key = "schedule-start:" .. generation, value = startTime,
        placeholder = "09:00", width = 110, controlSize = "sm",
        onChange = function(value) startTime = clean(value, 5) end }),
      ui.label({ text = "–", fontSize = 12 }),
      ui.input({ key = "schedule-end:" .. generation, value = endTime,
        placeholder = "10:00", width = 110, controlSize = "sm",
        onChange = function(value) endTime = clean(value, 5) end }),
      ui.input({ key = "schedule-title:" .. generation, value = title,
        placeholder = tr("schedule_block_placeholder"), flexGrow = 1, controlSize = "sm",
        onChange = function(value) title = clean(value, 80) end }),
    }),
    ui.button({ text = tr("add_block"), glyph = "plus", variant = "secondary", controlSize = "sm",
      enabled = #blocks < 32, onClick = addBlock }),
    notice and ui.label({ text = notice, fontSize = 10, color = "error", maxLines = 2 }) or ui.box({ height = 1 }),
    ui.scroll({ key = "weekly-schedule-blocks", height = 235, gap = 4, align = "stretch" },
      #rows > 0 and rows or { ui.label({ text = tr("no_schedule"), fontSize = 11,
        color = "on_surface_variant" }) }),
  }))
end

function onOpen()
  load()
  notice = nil
  render()
end
