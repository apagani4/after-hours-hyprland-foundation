local store = require("./local_store.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end
local tasks, notes, draftTask, notice, inputGeneration = {}, "", "", nil, 0

local savedNotes = ""

local function clean(value, limit)
  if type(value) ~= "string" then return "" end
  value = value:gsub("[%z\1-\8\11\12\14-\31]", "")
  if #value > limit then value = value:sub(1, limit) end
  return value
end

local function load()
  local data = store.load("day-board.json", {})
  tasks = type(data.tasks) == "table" and data.tasks or {}
  notes = clean(data.notes, 4000)
  savedNotes = notes
  local valid = {}
  for _, item in ipairs(tasks) do
    if type(item) == "table" and type(item.id) == "string" and type(item.title) == "string" then
      table.insert(valid, { id = clean(item.id, 48), title = clean(item.title, 80), done = item.done == true })
    end
    if #valid >= 20 then break end
  end
  tasks = valid
end

local function save(includeNotes)
  local nextNotes = includeNotes and notes or savedNotes
  if store.save("day-board.json", { version = 1, tasks = tasks, notes = nextNotes }) then
    savedNotes = nextNotes
    notice = nil
    return true
  end
  notice = tr("save_failed")
  return false
end

local function addTask(value)
  local title = clean(value or draftTask, 80):match("^%s*(.-)%s*$")
  if title == "" or #tasks >= 20 then notice = tr("task_limit"); render(); return end
  local id = tostring(math.floor(noctalia.nowMs())) .. "-" .. tostring(#tasks + 1)
  table.insert(tasks, { id = id, title = title, done = false })
  draftTask = ""
  inputGeneration += 1
  save()
  render()
end

local function setDone(id)
  for _, item in ipairs(tasks) do
    if item.id == id then item.done = not item.done; break end
  end
  save()
  render()
end

local function deleteTask(id)
  for index, item in ipairs(tasks) do
    if item.id == id then table.remove(tasks, index); break end
  end
  save()
  render()
end

function render()
  local rows = {}
  for _, item in ipairs(tasks) do
    table.insert(rows, ui.row({ key = "task:" .. item.id, gap = 6, align = "center" }, {
      ui.button({ glyph = item.done and "check" or "circle", tooltip = item.done and tr("mark_open") or tr("mark_done"),
        variant = "ghost", controlSize = "sm", onClick = function() setDone(item.id) end }),
      ui.label({ text = item.title, fontSize = 11, color = "on_surface",
        flexGrow = 1, maxWidth = item.done and 400 or 488, maxLines = 2 }),
      item.done and ui.label({ text = tr("task_completed"), fontSize = 11, fontWeight = "medium",
        color = "on_surface" }) or nil,
      ui.button({ glyph = "trash", tooltip = tr("delete_task"), variant = "ghost", controlSize = "sm",
        onClick = function() deleteTask(item.id) end }),
    }))
  end
  local body = {
    ui.row({ gap = 8, align = "center" }, {
      ui.label({ text = tr("day_board_title"), fontSize = 18, fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "close", tooltip = tr("close"), variant = "ghost", controlSize = "sm",
        onClick = function() panel.close() end }),
    }),
    ui.label({ text = tr("tasks_heading"), fontSize = 12, fontWeight = "bold" }),
    ui.row({ gap = 8, align = "center" }, {
      ui.input({ key = "new-task:" .. tostring(inputGeneration), value = draftTask,
        placeholder = tr("task_placeholder"), flexGrow = 1, controlSize = "sm",
        onChange = function(value) draftTask = clean(value, 80) end,
        onSubmit = function(value) addTask(value) end }),
      ui.button({ glyph = "plus", text = tr("add_task"), variant = "secondary", controlSize = "sm",
        enabled = #tasks < 20, onClick = function() addTask(draftTask) end }),
    }),
    ui.scroll({ key = "day-board-tasks", height = 142, gap = 2, align = "stretch" },
      #rows > 0 and rows or { ui.label({ text = tr("no_tasks"), fontSize = 11, color = "on_surface_variant" }) }),
    ui.label({ text = tr("notes_heading"), fontSize = 12, fontWeight = "bold" }),
    ui.input({ key = "day-board-notes", value = notes, multiline = true, height = 132,
      placeholder = tr("notes_placeholder"), onChange = function(value)
        local wasDirty = notes ~= savedNotes
        notes = clean(value, 4000)
        if wasDirty ~= (notes ~= savedNotes) then render() end
      end }),
    ui.row({ gap = 8, align = "center", justify = "space_between" }, {
      notice and ui.label({ text = notice, fontSize = 10, color = "error", flexGrow = 1, maxLines = 2 }) or ui.label({ text = tr(notes ~= savedNotes and "notes_dirty" or "notes_saved"),
        fontSize = 11, fontWeight = "medium", color = "on_surface", flexGrow = 1 }),
      ui.button({ text = tr("save_notes"), variant = "primary", controlSize = "sm",
        onClick = function() save(true); render() end }),
    }),
  }
  panel.render(ui.column({ gap = 9, padding = 16, fill = "surface", radius = 12, align = "stretch" }, body))
end

function onOpen()
  load()
  draftTask, notice = "", nil
  render()
end
