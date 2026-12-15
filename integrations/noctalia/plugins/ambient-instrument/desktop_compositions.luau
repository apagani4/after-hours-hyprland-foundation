-- Reusable widget layouts layered over Noctalia's native desktop_widgets config.
-- Only known After Hours widgets plus supported native desktop widget types participate.
-- Unknown widgets, widget settings, bar modules and dock favourites are untouched.

local function tr(key) return noctalia.tr("compositions." .. key) end
local profile = noctalia.pluginDataDir()
local libraryPath = profile and (profile .. "/desktop-compositions.json") or nil
local journalPath = profile and (profile .. "/desktop-composition-transaction.json") or nil
local busy, notice, choice = false, nil, ""
local savedName, savedIndex, nameInputGeneration, library = "", 0, 0, { version = 1, items = {} }
local widgetRows, outputRows = {}, {}

local typeRoles = {
  clock = "clock",
  calendar = "calendar",
  media_player = "media",
  sysmon = "system",
  ["after-hours/ambient-instrument:scene"] = "media",
  ["after-hours/system-atlas:atlas"] = "system",
  ["after-hours/system-atlas:cpu"] = "system",
  ["after-hours/system-atlas:memory"] = "system",
  ["after-hours/system-atlas:gpu"] = "system",
  ["after-hours/system-atlas:storage"] = "system",
  ["after-hours/system-atlas:network"] = "system",
}

local presets = {
  minimal = { title = "quiet", description = "quiet_tip", visible = { clock = true },
    required = {},
    anchor = { clock = { 0.14, 0.17 } } },
  everyday = { title = "everyday", description = "everyday_tip",
    visible = { clock = true, calendar = true },
    required = { clock = true, calendar = true },
    anchor = { clock = { 0.13, 0.16 }, calendar = { 0.15, 0.43 } } },
  ambient = { title = "ambient", description = "ambient_tip",
    visible = { clock = true, calendar = true, media = true },
    required = { clock = true, calendar = true, media = true },
    anchor = { clock = { 0.12, 0.14 }, calendar = { 0.14, 0.43 }, media = { 0.78, 0.56 } } },
  system = { title = "system", description = "system_tip",
    visible = { clock = true, calendar = true, system = true },
    required = { clock = true, calendar = true, system = true },
    anchor = { clock = { 0.12, 0.14 }, calendar = { 0.14, 0.45 }, system = { 0.80, 0.48 } } },
}

local function equal(a, b)
  if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.01 end
  return a == b
end

local function enabledOrDefault(value)
  if type(value) == "boolean" then return value end
  return true
end

local function validName(value)
  return type(value) == "string" and #value >= 1 and #value <= 32
    and value:match("^[%w _%-]+$") ~= nil
end

local function validId(value)
  return type(value) == "string" and #value <= 64 and value:match("^[%w_%-]+$") ~= nil
end

local function tomlValue(value)
  if type(value) == "boolean" then return value and "true" or "false" end
  if type(value) == "number" and value == value and math.abs(value) < 10000000 then
    return string.format("%.3f", value):gsub("0+$", ""):gsub("%.$", "")
  end
  if type(value) == "string" and #value <= 128 and value:match("^[%w_.%-]+$") then
    return '"' .. value .. '"'
  end
  return nil
end

local function safePath(path)
  return type(path) == "string" and #path <= 180
    and path:match("^desktop_widgets%.widget%.[%w_%-]+%.[%w_]+$") ~= nil
end

local function valueOf(path)
  local value = noctalia.getSetting(path)
  if value == nil and path:match("%.enabled$") then return true end
  return value
end

local function readOutputs()
  outputRows = noctalia.outputs() or {}
  table.sort(outputRows, function(a, b)
    if (a.x or 0) ~= (b.x or 0) then return (a.x or 0) < (b.x or 0) end
    if (a.y or 0) ~= (b.y or 0) then return (a.y or 0) < (b.y or 0) end
    return tostring(a.name) < tostring(b.name)
  end)
end

local function readWidgets()
  widgetRows = {}
  local order = noctalia.getSetting("desktop_widgets.widget_order") or {}
  local widgets = noctalia.getSetting("desktop_widgets.widget") or {}
  local seen, remaining = {}, {}
  for _, id in ipairs(order) do
    if validId(id) and type(widgets[id]) == "table" then
      table.insert(widgetRows, { id = id, data = widgets[id] })
      seen[id] = true
    end
  end
  for id, data in pairs(widgets) do
    if not seen[id] and validId(id) and type(data) == "table" then
      table.insert(remaining, { id = id, data = data })
    end
  end
  table.sort(remaining, function(a, b) return a.id < b.id end)
  for _, row in ipairs(remaining) do table.insert(widgetRows, row) end
end

local function activeOutput(widget)
  for _, output in ipairs(outputRows) do
    if output.name == widget.output then return output end
  end
  if widget.output == nil or widget.output == "" then return outputRows[1] end
  return nil
end

local function persist(path, value)
  if not path then return false end
  local encoded = noctalia.json.encode(value)
  if type(encoded) ~= "string" or #encoded > 65536 then return false end
  local pending = path .. ".new"
  if not noctalia.writeFile(pending, encoded) then return false end
  return noctalia.renameFile(pending, path) == true
end

local function validateComposition(record)
  if type(record) ~= "table" or record.version ~= 1 or not validName(record.name)
      or type(record.widgets) ~= "table" or #record.widgets > 48 then return nil end
  local seen, result = {}, { version = 1, name = record.name, widgets = {} }
  for _, row in ipairs(record.widgets) do
    if type(row) ~= "table" or typeRoles[row.type] == nil
        or type(row.role) ~= "number" or row.role % 1 ~= 0 or row.role < 1 or row.role > 16
        or type(row.index) ~= "number" or row.index % 1 ~= 0 or row.index < 1 or row.index > 48
        or type(row.x) ~= "number" or row.x ~= row.x or row.x < 0.03 or row.x > 0.97
        or type(row.y) ~= "number" or row.y ~= row.y or row.y < 0.03 or row.y > 0.97
        or type(row.enabled) ~= "boolean" then return nil end
    local key = row.type .. ":" .. row.role .. ":" .. row.index
    if seen[key] then return nil end
    seen[key] = true
    table.insert(result.widgets, { type = row.type, role = row.role, index = row.index,
      x = row.x, y = row.y, enabled = row.enabled })
  end
  return result
end

local function loadLibrary()
  library = { version = 1, items = {} }
  if not libraryPath then return false end
  local data = noctalia.readFile(libraryPath)
  if not data then return true end
  if #data > 65536 then return false end
  local decoded = noctalia.json.decode(data)
  if type(decoded) ~= "table" or decoded.version ~= 1 or type(decoded.items) ~= "table"
      or #decoded.items > 8 then return false end
  local names = {}
  for _, item in ipairs(decoded.items) do
    local valid = validateComposition(item)
    if not valid or names[string.lower(valid.name)] then return false end
    names[string.lower(valid.name)] = true
    table.insert(library.items, valid)
  end
  return true
end

local function loadJournal()
  if not journalPath then return nil end
  local data = noctalia.readFile(journalPath)
  if not data or #data > 32768 then return nil end
  local record = noctalia.json.decode(data)
  if type(record) ~= "table" or record.version ~= 1
      or (record.phase ~= "applying" and record.phase ~= "applied")
      or type(record.steps) ~= "table" or #record.steps > 160 then return nil end
  for _, step in ipairs(record.steps) do
    if type(step) ~= "table" or not safePath(step.path) or type(step.before) ~= type(step.after)
        or tomlValue(step.before) == nil or tomlValue(step.after) == nil then return nil end
  end
  return record
end

local function setConfig(path, value, done)
  local literal = tomlValue(value)
  if not safePath(path) or not literal then done(false); return end
  local accepted = noctalia.runAsync({ "noctalia", "msg", "config-set", path, literal }, function(result)
    local output = (result.stdout or "") .. (result.stderr or "")
    done(result.exitCode == 0 and not output:match("^%s*error:"))
  end, 6000)
  if not accepted then done(false) end
end

local function restoreSteps(record, index, state, done)
  index = index or #record.steps
  state = state or { ok = true, external = false, restored = false }
  if index == 0 then done(state); return end
  local step = record.steps[index]
  local current = valueOf(step.path)
  if equal(current, step.before) then
    restoreSteps(record, index - 1, state, done)
  elseif equal(current, step.after) then
    setConfig(step.path, step.before, function(ok)
      state.ok = state.ok and ok
      state.restored = state.restored or ok
      restoreSteps(record, index - 1, state, done)
    end)
  else
    state.external = true
    restoreSteps(record, index - 1, state, done)
  end
end

local function beginRestore(record, message)
  busy = true
  render()
  restoreSteps(record, #record.steps, nil, function(state)
    busy = false
    if not state.ok then
      notice = tr("failed")
    else
      if journalPath then noctalia.removeFile(journalPath) end
      notice = state.external and tr("external") or message
    end
    readWidgets()
    render()
  end)
end

local function addStep(steps, id, field, before, after)
  if equal(before, after) then return end
  local path = "desktop_widgets.widget." .. id .. "." .. field
  if safePath(path) and tomlValue(before) and tomlValue(after) then
    table.insert(steps, { path = path, before = before, after = after })
  end
end

local function positionOf(row)
  local data = row.data
  local output = activeOutput(data)
  if not output or type(data.cx) ~= "number" or type(data.cy) ~= "number"
      or type(output.width) ~= "number" or type(output.height) ~= "number"
      or output.width <= 0 or output.height <= 0 then return nil end
  return output, data
end

local function presetSteps(id)
  local preset = presets[id]
  if not preset then return {} end
  local steps, counts = {}, {}
  for _, row in ipairs(widgetRows) do
    local data = row.data
    local role = typeRoles[data.type]
    if role and validId(row.id) then
      counts[role] = (counts[role] or 0) + 1
      local index = counts[role]
      local targetVisible = preset.visible[role] == true
      local currentEnabled = enabledOrDefault(data.enabled)
      addStep(steps, row.id, "enabled", currentEnabled, targetVisible)
      if targetVisible then
        local output = positionOf(row)
        if output then
          local anchor = preset.anchor[role] or { 0.78, 0.56 }
          local x = math.clamp(anchor[1] + (index - 1) * 0.035, 0.04, 0.96)
          local y = math.clamp(anchor[2] + (index - 1) * 0.12, 0.05, 0.95)
          addStep(steps, row.id, "cx", data.cx, math.floor(output.width * x + 0.5))
          addStep(steps, row.id, "cy", data.cy, math.floor(output.height * y + 0.5))
          addStep(steps, row.id, "placement_width",
            type(data.placement_width) == "number" and data.placement_width or output.width, output.width)
          addStep(steps, row.id, "placement_height",
            type(data.placement_height) == "number" and data.placement_height or output.height, output.height)
        end
      end
    end
  end
  return steps
end

local function outputRoles()
  local roles = {}
  for index, output in ipairs(outputRows) do roles[output.name] = index end
  return roles
end

local function snapshotComposition(name)
  local roles, counts, entries = outputRoles(), {}, {}
  for _, row in ipairs(widgetRows) do
    local data = row.data
    if typeRoles[data.type] then
      local output = activeOutput(data)
      local role = output and roles[output.name] or nil
      local width = type(data.placement_width) == "number" and data.placement_width
        or (output and output.width)
      local height = type(data.placement_height) == "number" and data.placement_height
        or (output and output.height)
      if role and width and height and width > 0 and height > 0
          and type(data.cx) == "number" and type(data.cy) == "number" then
        local key = data.type .. ":" .. role
        counts[key] = (counts[key] or 0) + 1
        table.insert(entries, { type = data.type, role = role, index = counts[key],
          x = math.clamp(data.cx / width, 0.03, 0.97),
          y = math.clamp(data.cy / height, 0.03, 0.97),
          enabled = enabledOrDefault(data.enabled) })
      end
    end
  end
  return validateComposition({ version = 1, name = name, widgets = entries })
end

local function savedSteps(record)
  local steps, roles, counts = {}, outputRoles(), {}
  local indexed = {}
  for _, row in ipairs(widgetRows) do
    local data = row.data
    local output = typeRoles[data.type] and activeOutput(data) or nil
    local role = output and roles[output.name] or nil
    if role then
      local key = data.type .. ":" .. role
      counts[key] = (counts[key] or 0) + 1
      indexed[key .. ":" .. counts[key]] = row
    end
  end
  for _, saved in ipairs(record.widgets) do
    local key = saved.type .. ":" .. saved.role .. ":" .. saved.index
    local row = indexed[key]
    local output = row and positionOf(row)
    if row and output then
      addStep(steps, row.id, "cx", row.data.cx, math.floor(output.width * saved.x + 0.5))
      addStep(steps, row.id, "cy", row.data.cy, math.floor(output.height * saved.y + 0.5))
      addStep(steps, row.id, "placement_width",
        type(row.data.placement_width) == "number" and row.data.placement_width or output.width, output.width)
      addStep(steps, row.id, "placement_height",
        type(row.data.placement_height) == "number" and row.data.placement_height or output.height, output.height)
      addStep(steps, row.id, "enabled", enabledOrDefault(row.data.enabled), saved.enabled)
    end
  end
  return steps
end

local function prepareChoiceSteps()
  if choice:match("^builtin:") then return presetSteps(choice:sub(9)) end
  local index = tonumber(choice:match("^saved:(%d+)$"))
  local record = index and library.items[index]
  return record and savedSteps(record) or {}
end

local function applySteps(steps, partial)
  if busy then return end
  if #steps == 0 then notice = tr("no_managed"); render(); return end
  local record = { version = 1, phase = "applying", steps = steps }
  if not persist(journalPath, record) then notice = tr("failed"); render(); return end
  busy, notice = true, nil
  render()
  local function nextStep(index)
    if index > #steps then
      record.phase = "applied"
      if not persist(journalPath, record) then notice = tr("failed")
      else notice = partial and tr("partial_applied") or tr("current_applied") end
      busy = false
      choice = ""
      readWidgets()
      render()
      return
    end
    local step = steps[index]
    if not equal(valueOf(step.path), step.before) then
      restoreSteps(record, #steps, nil, function(state)
        if state.ok and journalPath then noctalia.removeFile(journalPath) end
        busy = false
        notice = state.external and tr("external") or tr("failed")
        readWidgets()
        render()
      end)
      return
    end
    setConfig(step.path, step.after, function(ok)
      if ok then
        nextStep(index + 1)
      else
        restoreSteps(record, #steps, nil, function(state)
          if state.ok and journalPath then noctalia.removeFile(journalPath) end
          busy = false
          notice = tr("failed")
          readWidgets()
          render()
        end)
      end
    end)
  end
  nextStep(1)
end

local function saveCurrent()
  local name = (savedName or ""):match("^%s*(.-)%s*$")
  if not validName(name) then notice = tr("name_invalid"); render(); return end
  if #library.items >= 8 then notice = tr("invalid"); render(); return end
  for _, item in ipairs(library.items) do
    if string.lower(item.name) == string.lower(name) then notice = tr("name_invalid"); render(); return end
  end
  local snapshot = snapshotComposition(name)
  if not snapshot or #snapshot.widgets == 0 then notice = tr("no_managed"); render(); return end
  table.insert(library.items, snapshot)
  if not persist(libraryPath, library) then
    table.remove(library.items)
    notice = tr("failed")
  else
    savedName = ""
    -- Declarative text inputs are intentionally uncontrolled in Noctalia 5.6:
    -- a new key remounts this one field after save so it visibly clears.
    nameInputGeneration += 1
    savedIndex = #library.items
    choice = "saved:" .. savedIndex
    notice = tr("saved_ok")
  end
  render()
end

local function importClipboard()
  local text = noctalia.clipboardText()
  if type(text) ~= "string" or #text > 16384 then notice = tr("invalid"); render(); return end
  local record = validateComposition(noctalia.json.decode(text))
  if not record or #record.widgets == 0 or #library.items >= 8 then
    notice = tr("invalid"); render(); return
  end
  for _, item in ipairs(library.items) do
    if string.lower(item.name) == string.lower(record.name) then notice = tr("name_invalid"); render(); return end
  end
  table.insert(library.items, record)
  if not persist(libraryPath, library) then
    table.remove(library.items)
    notice = tr("failed")
  else
    savedIndex = #library.items
    choice = "saved:" .. savedIndex
    notice = tr("imported")
  end
  render()
end

local function exportSelected()
  local index = tonumber(choice:match("^saved:(%d+)$"))
  local record = index and library.items[index]
  local encoded = record and noctalia.json.encode(record) or nil
  if type(encoded) ~= "string" or #encoded > 16384
      or not noctalia.copyToClipboard(encoded, "application/json") then
    notice = tr("invalid")
  else
    notice = tr("copied")
  end
  render()
end

local function deleteSelected()
  local index = tonumber(choice:match("^saved:(%d+)$"))
  if not index or not library.items[index] then return end
  local removed = table.remove(library.items, index)
  if not persist(libraryPath, library) then
    table.insert(library.items, index, removed)
    notice = tr("failed")
  else
    choice, savedIndex, notice = "", 0, nil
  end
  render()
end

local function openNativeEditor()
  noctalia.runAsync({ "noctalia", "msg", "desktop-widgets-edit" }, function(result)
    if result.exitCode == 0 then panel.close() else notice = tr("failed"); render() end
  end)
end

local function compositionButton(id)
  local item = presets[id]
  local selected = choice == "builtin:" .. id
  return ui.column({ gap = 3, flexGrow = 1, align = "stretch" }, {
    ui.button({ key = "composition:" .. id, text = tr(item.title),
      variant = selected and "secondary" or "outline", controlSize = "md",
      enabled = not busy, onClick = function() choice = "builtin:" .. id; notice = nil; render() end }),
    ui.label({ text = tr(item.description), fontSize = 10,
      color = "on_surface_variant", maxLines = 2 }),
  })
end

local function sketch()
  local markers, seen = {}, {}
  local roleGlyph = { clock = "clock", calendar = "calendar", media = "vinyl", system = "cpu" }
  local roleFill = { clock = "primary_container", calendar = "secondary_container",
    media = "tertiary_container", system = "surface_container_high" }
  local custom = tonumber(choice:match("^saved:(%d+)$"))
  local customRecord = custom and library.items[custom]
  local builtin = choice:match("^builtin:(.+)$")
  for _, row in ipairs(widgetRows) do
    local role = typeRoles[row.data.type]
    if role and not seen[role] then
      seen[role] = true
      local x, y = row.data.cx, row.data.cy
      local visible = enabledOrDefault(row.data.enabled)
      if builtin and presets[builtin] then
        visible = presets[builtin].visible[role] == true
        local anchor = presets[builtin].anchor[role]
        if anchor then x, y = anchor[1], anchor[2] end
      elseif customRecord then
        local saved
        for _, item in ipairs(customRecord.widgets) do
          if item.type == row.data.type then saved = item; break end
        end
        visible = saved ~= nil and saved.enabled or false
        if saved then x, y = saved.x, saved.y end
      else
        local output = activeOutput(row.data)
        local width = type(row.data.placement_width) == "number" and row.data.placement_width
          or (output and output.width)
        local height = type(row.data.placement_height) == "number" and row.data.placement_height
          or (output and output.height)
        if width and width > 0 then x = (tonumber(x) or 0) / width end
        if height and height > 0 then y = (tonumber(y) or 0) / height end
      end
      if visible and type(x) == "number" and type(y) == "number" then
        local px, py = math.floor(8 + math.clamp(x, 0.04, 0.88) * 166),
          math.floor(7 + math.clamp(y, 0.06, 0.82) * 88)
        table.insert(markers, ui.row({ key = "sketch:" .. role, width = 30, height = 20,
          translateX = px, translateY = py - 118, fill = roleFill[role], radius = 6,
          align = "center", justify = "center" }, {
          ui.glyph({ name = roleGlyph[role], size = 12, color = "on_surface" }),
        }))
      end
    end
  end
  local canvas = { ui.box({ width = 204, height = 118, fill = "surface_container_low",
    border = "outline_variant/0.55", borderWidth = 1, radius = 8 }) }
  for _, marker in ipairs(markers) do table.insert(canvas, marker) end
  return ui.column({ width = 204, height = 118, clip = true, align = "start" }, canvas)
end

function render()
  readOutputs()
  readWidgets()
  local steps = prepareChoiceSteps()
  local counts, countsByType = { clock = 0, calendar = 0, media = 0, system = 0 }, {}
  for _, row in ipairs(widgetRows) do
    local role = typeRoles[row.data.type]
    if role then
      counts[role] += 1
      countsByType[row.data.type] = (countsByType[row.data.type] or 0) + 1
    end
  end

  local missingSeen, missing = {}, {}
  local presetId = choice:match("^builtin:(.+)$")
  if presetId and presets[presetId] then
    for role, required in pairs(presets[presetId].required) do
      if required and counts[role] == 0 then missingSeen[role] = true end
    end
  else
    local index = tonumber(choice:match("^saved:(%d+)$"))
    local saved = index and library.items[index]
    for _, item in ipairs(saved and saved.widgets or {}) do
      if (countsByType[item.type] or 0) < item.index then
        local role = typeRoles[item.type]
        if role then missingSeen[role] = true end
      end
    end
  end
  for _, role in ipairs({ "clock", "calendar", "media", "system" }) do
    if missingSeen[role] then table.insert(missing, tr(role == "media" and "ambient" or role)) end
  end

  local managed = {}
  for _, role in ipairs({ "clock", "calendar", "media", "system" }) do
    local labelKey = role == "media" and "ambient" or role
    local glyph = ({ clock = "clock", calendar = "calendar", media = "vinyl", system = "cpu" })[role]
    table.insert(managed, ui.row({ gap = 6, align = "center" }, {
      ui.glyph({ name = glyph, size = 14, color = "primary" }),
      ui.label({ text = tr(labelKey), fontSize = 10, color = "on_surface_variant",
        flexGrow = 1, maxLines = 1 }),
      ui.label({ text = tostring(counts[role]), fontSize = 11, fontWeight = "bold",
        color = "on_surface", maxLines = 1 }),
    }))
  end

  local currentCustom = tonumber(choice:match("^saved:(%d+)$"))
  local affected = {}
  for _, step in ipairs(steps) do
    local id = step.path:match("^desktop_widgets%.widget%.([%w_%-]+)%.")
    if id then affected[id] = true end
  end
  local affectedCount = 0
  for _ in pairs(affected) do affectedCount += 1 end

  local names, options = {}, {}
  for _, item in ipairs(library.items) do table.insert(names, item.name) end
  table.insert(options, ui.row({ gap = 8, align = "stretch" },
    { compositionButton("minimal"), compositionButton("everyday") }))
  table.insert(options, ui.row({ gap = 8, align = "stretch" },
    { compositionButton("ambient"), compositionButton("system") }))
  if #names > 0 then
    table.insert(options, ui.separator({ color = "outline_variant" }))
    table.insert(options, ui.label({ text = tr("saved"), fontSize = 13, fontWeight = "bold" }))
    table.insert(options, ui.row({ gap = 8, align = "center" }, {
      ui.select({ key = "composition:saved", options = names,
        selectedIndex = math.max(0, math.min(#names - 1, (currentCustom or savedIndex) - 1)),
        width = 250, controlSize = "sm", enabled = not busy,
        onChange = function(index)
          savedIndex = tonumber(index or 0) + 1
          choice = "saved:" .. savedIndex
          render()
        end }),
      ui.button({ text = tr("delete"), variant = "ghost", controlSize = "sm",
        enabled = currentCustom ~= nil and not busy, onClick = deleteSelected }),
      ui.button({ glyph = "copy", tooltip = tr("copy"), variant = "ghost", controlSize = "sm",
        enabled = currentCustom ~= nil, onClick = exportSelected }),
    }))
  end
  if #missing > 0 then
    table.insert(options, ui.separator({ color = "outline_variant" }))
    table.insert(options, ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "components", size = 17, color = "tertiary" }),
      ui.label({ text = tr("missing_widgets") .. " · " .. table.concat(missing, ", "),
        fontSize = 11, color = "on_surface_variant", flexGrow = 1, maxLines = 2 }),
    }))
    table.insert(options, ui.button({ text = tr("add_widgets"), glyph = "arrow-up-right",
      variant = "outline", controlSize = "sm", enabled = not busy, onClick = openNativeEditor }))
    table.insert(options, ui.label({ text = tr("missing_tip"), fontSize = 10,
      color = "on_surface_variant", maxLines = 2 }))
  end
  table.insert(options, ui.separator({ color = "outline_variant" }))
  table.insert(options, ui.row({ gap = 8, align = "center" }, {
    ui.button({ text = tr("editor"), variant = "ghost", controlSize = "sm",
      enabled = not busy, onClick = openNativeEditor }),
    ui.spacer({ flexGrow = 1 }),
    ui.button({ text = tr("import"), variant = "ghost", controlSize = "sm",
      enabled = not busy, onClick = importClipboard }),
  }))
  table.insert(options, ui.row({ gap = 7, align = "center" }, {
    ui.input({ key = "composition:name:" .. tostring(nameInputGeneration),
      value = savedName, placeholder = tr("save_name"),
      width = 245, controlSize = "sm", onChange = function(value) savedName = tostring(value or "") end }),
    ui.button({ text = tr("save"), variant = "outline", controlSize = "sm",
      enabled = not busy and #library.items < 8, onClick = saveCurrent }),
  }))

  local selectedSaved = currentCustom and library.items[currentCustom]
  local statusText
  if selectedSaved then
    local noun = affectedCount == 1 and tr("affected_one") or tr("affected_many")
    statusText = tr("pending") .. " · " .. selectedSaved.name .. " · "
      .. tostring(affectedCount) .. " " .. noun
  elseif choice ~= "" then
    local noun = affectedCount == 1 and tr("affected_one") or tr("affected_many")
    statusText = tr("pending") .. " · " .. tostring(affectedCount) .. " " .. noun
  else
    statusText = tr("applied") .. " · " .. tr("current_layout")
  end
  if #missing > 0 and choice ~= "" then
    statusText = statusText .. " · " .. tr("missing_widgets") .. " " .. table.concat(missing, ", ")
  end

  local body = {
    ui.row({ gap = 10, align = "center" }, {
      ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
        ui.label({ text = tr("title"), fontSize = 21, fontWeight = "bold", maxLines = 1 }),
        ui.label({ text = tr("subtitle"), fontSize = 11, color = "on_surface_variant", maxLines = 2 }),
      }),
      ui.button({ glyph = "close", tooltip = tr("close"), variant = "ghost", controlSize = "sm",
        onClick = function() panel.close() end }),
    }),
    ui.separator({ color = "outline_variant" }),
    ui.label({ text = tr("preview_label"), fontSize = 10, color = "on_surface_variant", maxLines = 1 }),
    ui.row({ gap = 12, align = "center", justify = "space_between" }, {
      ui.column({ gap = 5, flexGrow = 1, align = "stretch" }, managed),
      sketch(),
    }),
    ui.scroll({ key = "composition-options", flexGrow = 1, gap = 8, align = "stretch" }, options),
    ui.label({ text = statusText, fontSize = 11, color = #missing > 0 and "tertiary"
      or (choice ~= "" and "secondary" or "on_surface_variant"), maxLines = 2 }),
  }
  if notice then table.insert(body, ui.label({ text = notice, fontSize = 11,
    color = (notice == tr("failed") or notice == tr("invalid")) and "error" or "on_surface_variant",
    maxLines = 2 })) end
  table.insert(body, ui.separator({ color = "outline_variant" }))
  table.insert(body, ui.row({ gap = 8, align = "center", justify = "space_between" }, {
    ui.button({ text = tr("undo"), variant = "ghost", controlSize = "sm",
      enabled = not busy and loadJournal() ~= nil and loadJournal().phase == "applied",
      onClick = function() local record = loadJournal(); if record then beginRestore(record) end end }),
    ui.button({ text = tr("discard"), variant = "outline", controlSize = "sm",
      enabled = not busy and choice ~= "", onClick = function() choice = ""; notice = nil; render() end }),
    ui.button({ text = #missing > 0 and tr("apply_available") or tr("apply"),
      variant = "primary", controlSize = "sm", enabled = not busy and #steps > 0,
      onClick = function() applySteps(prepareChoiceSteps(), #missing > 0) end }),
  }))
  panel.render(ui.column({ gap = 6, padding = 12, align = "stretch", flexGrow = 1 }, body))
end
function onOpen()
  busy, notice, choice, savedName, savedIndex, nameInputGeneration = false, nil, "", "", 0, 0
  if not loadLibrary() then notice = tr("invalid") end
  local record = loadJournal()
  if record and record.phase == "applying" then
    beginRestore(record, tr("recovered"))
  else
    render()
  end
end

function onClose() end
function onConfigChanged() if not busy then render() end end
