local contract = require("./widget_contract.luau")
local store = require("./local_store.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end

local function clean(value, limit)
  if type(value) ~= "string" then return "" end
  value = value:gsub("[%z\1-\8\11\12\14-\31]", "")
  if #value > limit then value = value:sub(1, limit) end
  return value
end

local function load()
  local data = store.load("day-board.json", {})
  local tasks, notes = {}, clean(data.notes, 4000)
  for _, item in ipairs(type(data.tasks) == "table" and data.tasks or {}) do
    if type(item) == "table" and type(item.id) == "string" and type(item.title) == "string" then
      table.insert(tasks, { id = clean(item.id, 48), title = clean(item.title, 80), done = item.done == true })
    end
    if #tasks >= 20 then break end
  end
  return tasks, notes
end

local function toggle(id)
  local tasks, notes = load()
  for _, item in ipairs(tasks) do
    if item.id == id then item.done = not item.done; break end
  end
  store.save("day-board.json", { version = 1, tasks = tasks, notes = notes })
  update()
end

function update()
  noctalia.setUpdateInterval(3000)
  local tasks, notes = load()
  local open = {}
  for _, item in ipairs(tasks) do if not item.done then table.insert(open, item) end end
  local hasContent = #tasks > 0 or notes ~= ""
  contract.setVisible(hasContent)
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "checklist", size = 17, color = "primary" }),
      ui.label({ text = tr("day_board_title"), fontSize = 13, fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "edit", tooltip = tr("edit_day_board"), variant = "ghost", controlSize = "sm",
        onClick = function() noctalia.togglePanel("after-hours/ambient-instrument:day_board_panel") end }),
    }),
  }
  if #open == 0 then
    table.insert(children, ui.label({ text = #tasks > 0 and tr("tasks_complete") or tr("no_tasks"),
      fontSize = 11, color = "on_surface_variant", maxLines = 2 }))
  else
    for index = 1, math.min(4, #open) do
      local item = open[index]
      table.insert(children, ui.row({ key = "open-task:" .. item.id, gap = 6, align = "center" }, {
        ui.button({ glyph = "circle", tooltip = tr("mark_done"), variant = "ghost", controlSize = "sm",
          onClick = function() toggle(item.id) end }),
        ui.label({ text = item.title, fontSize = 11, color = "on_surface", flexGrow = 1, maxLines = 2 }),
      }))
    end
  end
  if notes ~= "" then
    local firstLine = notes:match("([^\n]+)") or ""
    table.insert(children, ui.label({ text = firstLine, fontSize = 10,
      color = "on_surface_variant", maxLines = 2 }))
  end
  desktopWidget.render(ui.column(contract.merge({ gap = 5, align = "stretch" }), children))
end

update()
