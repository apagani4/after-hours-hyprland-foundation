-- Reusable widget layouts layered over Noctalia's native desktop_widgets config.
-- Only known After Hours widgets plus supported native desktop widget types participate.
-- Unknown widgets, widget settings, bar modules and dock favourites are untouched.

local grid = require("./widget_grid.luau")
local function tr(key) return noctalia.tr("compositions." .. key) end
local profile = noctalia.pluginDataDir()
local journalPath = profile and (profile .. "/desktop-composition-transaction.json") or nil
local MAX_JOURNAL_BYTES = 65536
local MAX_JOURNAL_STEPS = 160
local busy, notice, choice = false, nil, ""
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
  ["after-hours/ambient-instrument:editorial_clock"] = "clock",
  ["after-hours/ambient-instrument:agenda"] = "calendar",
  ["after-hours/ambient-instrument:day_board"] = "tasks",
  ["after-hours/ambient-instrument:pomodoro"] = "timer",
  ["after-hours/ambient-instrument:weekly_schedule"] = "schedule",
  ["after-hours/ambient-instrument:quick_access"] = "quick",
}

local presets = {
  minimal = { title = "quiet", description = "quiet_tip", visible = { clock = true },
    required = { clock = 1 }, layout = { clock = { 1, 1 } } },
  everyday = { title = "everyday", description = "everyday_tip",
    visible = { clock = true, calendar = true },
    required = { clock = 1, calendar = 1 },
    layout = { clock = { 1, 1 }, calendar = { 2, 1 } } },
  ambient = { title = "ambient", description = "ambient_tip",
    visible = { clock = true, calendar = true, media = true },
    required = { clock = 1, calendar = 1, media = 1 },
    layout = { clock = { 1, 1 }, calendar = { 1, 2 }, media = { 2, 1 } } },
  system = { title = "system", description = "system_tip",
    visible = { clock = true, calendar = true, system = true },
    required = { clock = 1, calendar = 1, system = 1 },
    layout = { clock = { 1, 1 }, calendar = { 1, 2 }, system = { 2, 1 } } },
  study = { title = "study", description = "study_tip",
    visible = { clock = true, tasks = true, timer = true, schedule = true },
    required = { clock = 1, tasks = 1, timer = 1, schedule = 1 },
    layout = { clock = { 1, 1 }, tasks = { 1, 2 }, timer = { 1, 4 }, schedule = { 2, 1 } } },
  portable = { title = "portable", description = "portable_tip",
    visible = { clock = true, calendar = true, battery = true },
    required = { clock = 1, calendar = 1, battery = 1 },
    layout = { clock = { 1, 1 }, calendar = { 1, 2 }, battery = { 2, 1 } } },
}

local roleOrder = { "clock", "calendar", "media", "system", "tasks", "timer", "schedule", "quick", "battery" }
local roleType = {
  clock = "clock", calendar = "calendar", media = "ambient", system = "system",
  tasks = "tasks", timer = "timer", schedule = "schedule", quick = "quick", battery = "battery",
}
local gridSizes = {
  clock = grid.sizes["1x1"], calendar = grid.sizes["1x2"],
  media = grid.sizes["1x2"], system = grid.sizes["1x2"],
  tasks = grid.sizes["1x2"], timer = grid.sizes["1x1"],
  schedule = grid.sizes["1x2"], quick = grid.sizes["1x1"],
  battery = grid.sizes["1x1"],
}

local function widgetSize(role, data)
  local default = gridSizes[role]
  return type(data.box_width) == "number" and data.box_width > 0 and data.box_width or (default and default[1] or 0),
    type(data.box_height) == "number" and data.box_height > 0 and data.box_height or (default and default[2] or 0)
end

local function equal(a, b)
  if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.01 end
  return a == b
end

local function enabledOrDefault(value)
  if type(value) == "boolean" then return value end
  return true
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
  if not path or #value.steps > MAX_JOURNAL_STEPS then return false end
  local encoded = noctalia.json.encode(value)
  if type(encoded) ~= "string" or #encoded > MAX_JOURNAL_BYTES then return false end
  local pending = path .. ".new"
  if not noctalia.writeFile(pending, encoded) then return false end
  return noctalia.renameFile(pending, path) == true
end

local function loadJournal()
  if not journalPath then return nil end
  local data = noctalia.readFile(journalPath)
  if not data or #data > MAX_JOURNAL_BYTES then return nil end
  local record = noctalia.json.decode(data)
  if type(record) ~= "table" or record.version ~= 1
      or (record.phase ~= "applying" and record.phase ~= "applied")
      or type(record.steps) ~= "table" or #record.steps > MAX_JOURNAL_STEPS then return nil end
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
      -- A recipe places the first instance of a role. Additional user-created
      -- instances keep their native geometry instead of being stacked on it.
      if targetVisible and index == 1 then
        local output = positionOf(row)
        if output then
          local anchor = preset.layout[role]
          if anchor then
            local size = gridSizes[role]
            if size then
              local x = anchor[1] == 1 and (output.width / 2 - (grid.column / 2 + grid.gap / 2))
                or (output.width / 2 + (grid.column / 2 + grid.gap / 2))
              if size[1] > 304 then x = output.width / 2 end
              local y = 64 + (anchor[2] - 1) * 128 + size[2] / 2
              addStep(steps, row.id, "cx", data.cx, math.floor(x + 0.5))
              addStep(steps, row.id, "cy", data.cy, math.floor(y + 0.5))
              if type(data.box_width) == "number" then
                addStep(steps, row.id, "box_width", data.box_width, size[1])
              end
              if type(data.box_height) == "number" then
                addStep(steps, row.id, "box_height", data.box_height, size[2])
              end
            end
          end
        end
      end
    end
  end
  return steps
end

local function prepareChoiceSteps()
  local id = choice:match("^builtin:(.+)$")
  return id and presetSteps(id) or {}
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

local function openNativeEditor()
  noctalia.runAsync({ "noctalia", "msg", "desktop-widgets-edit" }, function(result)
    if result.exitCode == 0 then panel.close() else notice = tr("failed"); render() end
  end)
end

local function compositionButton(id, missing)
  local item = presets[id]
  local selected = choice == "builtin:" .. id
  return ui.column({ gap = 3, flexGrow = 1, align = "stretch" }, {
    ui.button({ key = "composition:" .. id, text = tr(item.title),
      variant = selected and "secondary" or "outline", controlSize = "md",
      enabled = not busy, onClick = function() choice = "builtin:" .. id; notice = nil; render() end }),
    ui.label({ text = tr(item.description), fontSize = 10,
      color = "on_surface_variant", maxLines = 3 }),
    missing and ui.label({ text = missing, fontSize = 10, color = "tertiary", maxLines = 2 }) or nil,
  })
end

local function widgetSummaryRow(row)
  local role = typeRoles[row.data.type]
  local output = activeOutput(row.data)
  local width, height = widgetSize(role, row.data)
  local enabled = enabledOrDefault(row.data.enabled)
  local outputName = output and output.name or tr("unknown_output")
  local geometry = type(row.data.cx) == "number" and type(row.data.cy) == "number"
    and string.format("%s · %.0f, %.0f · %.0f×%.0f", outputName, row.data.cx, row.data.cy, width, height)
    or outputName
  local glyph = ({ clock = "clock", calendar = "calendar", media = "vinyl", system = "cpu",
    tasks = "checklist", timer = "timer", schedule = "calendar-time", quick = "apps", battery = "battery" })[role]
  return ui.row({ key = "instance:" .. row.id, gap = 8, padding = 7, align = "center",
    fill = "surface_container_low", radius = 8 }, {
    ui.glyph({ name = glyph or "components", size = 15, color = enabled and "primary" or "on_surface_variant" }),
    ui.column({ gap = 1, flexGrow = 1, align = "start" }, {
      ui.label({ text = tr(roleType[role] or "system") .. " · " .. row.id,
        fontSize = 11, fontWeight = "medium", color = "on_surface", maxLines = 1 }),
      ui.label({ text = geometry, fontSize = 9, color = "on_surface_variant", maxLines = 1 }),
    }),
    ui.label({ text = enabled and tr("widget_active") or tr("widget_hidden"),
      fontSize = 9, color = enabled and "primary" or "on_surface_variant", maxLines = 1 }),
  })
end

function render()
  readOutputs()
  readWidgets()
  local steps = prepareChoiceSteps()
  local counts, activeCounts = {}, {}
  for _, row in ipairs(widgetRows) do
    local role = typeRoles[row.data.type]
    if role then
      counts[role] = (counts[role] or 0) + 1
      if enabledOrDefault(row.data.enabled) then activeCounts[role] = (activeCounts[role] or 0) + 1 end
    end
  end

  local missingByRole, missing = {}, {}
  local presetId = choice:match("^builtin:(.+)$")
  if presetId and presets[presetId] then
    for role, required in pairs(presets[presetId].required) do
      local absent = math.max(0, required - (counts[role] or 0))
      if absent > 0 then missingByRole[role] = absent end
    end
  end
  local missingTotal, presentTotal, activeTotal = 0, 0, 0
  for _, role in ipairs(roleOrder) do
    presentTotal += counts[role] or 0
    activeTotal += activeCounts[role] or 0
    local absent = missingByRole[role] or 0
    if absent > 0 then
      missingTotal += absent
      table.insert(missing, tr(roleType[role]) .. " × " .. tostring(absent))
    end
  end

  local affected = {}
  for _, step in ipairs(steps) do
    local id = step.path:match("^desktop_widgets%.widget%.([%w_%-]+)%.")
    if id then affected[id] = true end
  end
  local affectedCount = 0
  for _ in pairs(affected) do affectedCount += 1 end

  local options = {}
  table.insert(options, ui.label({ text = tr("instances_title"), fontSize = 13, fontWeight = "bold" }))
  if #widgetRows == 0 then
    table.insert(options, ui.label({ text = tr("no_instances"), fontSize = 11,
      color = "on_surface_variant", maxLines = 2 }))
  else
    for _, row in ipairs(widgetRows) do
      if typeRoles[row.data.type] then table.insert(options, widgetSummaryRow(row)) end
    end
  end
  table.insert(options, ui.separator({ color = "outline_variant" }))
  table.insert(options, ui.label({ text = tr("recipes_title"), fontSize = 13, fontWeight = "bold" }))
  local function missingFor(id)
    local absent = {}
    for role, required in pairs(presets[id].required) do
      local count = counts[role] or 0
      if count < required then
        local amount = required - count
        table.insert(absent, tr(roleType[role]) .. (amount > 1 and " × " .. tostring(amount) or ""))
      end
    end
    table.sort(absent)
    return #absent > 0 and tr("needs") .. " " .. table.concat(absent, ", ") or nil
  end
  table.insert(options, ui.row({ gap = 8, align = "stretch" },
    { compositionButton("minimal", missingFor("minimal")), compositionButton("everyday", missingFor("everyday")) }))
  table.insert(options, ui.row({ gap = 8, align = "stretch" },
    { compositionButton("ambient", missingFor("ambient")), compositionButton("system", missingFor("system")) }))
  table.insert(options, ui.row({ gap = 8, align = "stretch" },
    { compositionButton("study", missingFor("study")), (counts.battery or 0) > 0
      and compositionButton("portable", missingFor("portable")) or nil }))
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
  if #missing == 0 then table.insert(options, ui.button({ text = tr("editor"), variant = "ghost", controlSize = "sm",
    enabled = not busy, onClick = openNativeEditor })) end

  local selectedPreset = choice:match("^builtin:(.+)$")
  local selectedName = (selectedPreset and presets[selectedPreset] and tr(presets[selectedPreset].title))
    or tr("current_layout")
  local appliedName = tr("current_layout")
  if choice == "" then
    for _, id in ipairs({ "minimal", "everyday", "ambient", "system", "study" }) do
      local absent = false
      for role, required in pairs(presets[id].required) do
        if (counts[role] or 0) < required then absent = true; break end
      end
      if not absent and #presetSteps(id) == 0 then appliedName = tr(presets[id].title); break end
    end
  end
  local pending = choice ~= "" and (#steps > 0 or #missing > 0)
  local statusText = pending and (tr("draft") .. " · " .. selectedName .. " · "
    .. tostring(affectedCount) .. " " .. tr(affectedCount == 1 and "affected_one" or "affected_many"))
    or (tr("applied") .. " · " .. (choice ~= "" and selectedName or appliedName))
  if #missing > 0 and pending then statusText = statusText .. " · " .. tr("missing_widgets") .. ": " .. table.concat(missing, ", ") end
  local journal = loadJournal()

  local compact = false
  local focused = noctalia.focusedOutputName()
  for _, output in ipairs(noctalia.outputs()) do
    if output.name == focused then compact = output.height <= 540; break end
  end
  local body = {
    ui.row({ gap = 10, align = "center" }, {
      ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
        ui.label({ text = tr("title"), fontSize = 21, fontWeight = "bold", maxLines = 1 }),
        ui.label({ text = tr("subtitle"), fontSize = 11, color = "on_surface_variant", maxLines = 3 }),
      }),
      ui.button({ glyph = "close", tooltip = tr("close"), variant = "ghost", controlSize = "sm",
        onClick = function() panel.close() end }),
    }),
    ui.label({ text = tr("inventory_summary") .. " · " .. tostring(presentTotal) .. " "
      .. tr("present") .. " · " .. tostring(activeTotal) .. " " .. tr("active") .. " · "
      .. tostring(missingTotal) .. " " .. tr(missingTotal == 1 and "missing_one" or "missing_many"), fontSize = 10,
      color = missingTotal > 0 and "tertiary" or "on_surface_variant", maxLines = 2 }),
    ui.scroll({ key = "composition-options", height = compact and 248 or nil, flexGrow = compact and 0 or 1, gap = 8, align = "stretch" }, options),
    ui.label({ text = statusText, fontSize = 11, fontWeight = "medium",
      color = pending and "secondary" or "primary", maxLines = 2 }),
  }
  if notice then table.insert(body, ui.label({ text = notice, fontSize = 11,
    color = (notice == tr("failed") or notice == tr("invalid")) and "error" or "on_surface_variant",
    maxLines = 2 })) end
  table.insert(body, ui.separator({ color = "outline_variant" }))
  table.insert(body, ui.row({ gap = 8, align = "center", justify = "space_between" }, {
    ui.button({ text = tr("undo"), variant = "ghost", controlSize = "sm",
      enabled = not busy and journal ~= nil and journal.phase == "applied",
      onClick = function() local record = loadJournal(); if record then beginRestore(record) end end }),
    ui.button({ text = tr("discard"), variant = pending and "outline" or "ghost", controlSize = "sm",
      enabled = not busy and pending, onClick = function() choice = ""; notice = nil; render() end }),
    ui.button({ text = tr("apply"),
      variant = #steps > 0 and "primary" or "ghost", controlSize = "sm",
      enabled = not busy and #steps > 0,
      onClick = function() applySteps(prepareChoiceSteps(), #missing > 0) end }),
  }))
  panel.render(ui.column({ gap = 6, padding = 12, align = "stretch", flexGrow = 1 }, body))
end
function onOpen()
  busy, notice, choice = false, nil, ""
  local record = loadJournal()
  if record and record.phase == "applying" then
    beginRestore(record, tr("recovered"))
  else
    render()
  end
end

function onClose() end
function onConfigChanged() if not busy then render() end end
