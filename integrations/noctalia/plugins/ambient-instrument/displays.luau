local snapshot, notice, target, anchor, direction, offset
local settingsMode, settingsScale, settingsTransform
local open, busy, generation = false, false, 0
local directions = { "left", "right", "above", "below" }

local function tr(key) return noctalia.tr("displays." .. key) end

local function request(action, ...)
  if busy then return end
  local exe = noctalia.getenv("AFTER_HOURS_DISPLAY_LAYOUT")
  if not exe or exe == "" then notice = tr("unavailable"); render(); return end
  local ticket = generation
  busy = true
  if action ~= "status" then notice = nil; render() end
  if noctalia.runAsync({ exe, action, ... }, function(result)
    if ticket ~= generation or not open then return end
    busy = false
    local data = result.exitCode == 0 and noctalia.json.decode(result.stdout or "") or nil
    if data then
      snapshot = data
    else
      notice = tr(action == "restore_saved" and "no_saved" or (action == "status" and "unavailable" or "failed"))
      if action ~= "status" then request("status"); return end
    end
    panel.setWantsSecondTicks(snapshot and snapshot.pending or false)
    render()
  end) then return end
  busy = false
  notice = tr("unavailable")
  render()
end

local function size(m)
  local w, h = m.width, m.height
  if m.transform % 2 == 1 then w, h = h, w end
  return math.round(w / m.scale), math.round(h / m.scale)
end

local function map(names)
  local entries, left, top, right, bottom = {}, math.huge, math.huge, -math.huge, -math.huge
  for _, name in ipairs(names) do
    local m = snapshot.monitors[name]
    local w, h = size(m)
    left, top = math.min(left, m.x), math.min(top, m.y)
    right, bottom = math.max(right, m.x + w), math.max(bottom, m.y + h)
    table.insert(entries, { name = name, monitor = m, x = m.x, y = m.y, w = w, h = h })
  end
  if #entries == 0 then return end
  local scale = math.min(458 / math.max(1, right - left), 128 / math.max(1, bottom - top))
  local tiles, columnOffset = {}, 0
  for _, m in ipairs(entries) do
    local w, h = m.w * scale, m.h * scale
    local picked = m.name == target
    local children = {}
    if w >= 60 and h >= 30 then
      local monitor = m.monitor
      local details = string.format("%d×%d · %gHz · %g×", monitor.width, monitor.height,
        monitor.refreshRate, monitor.scale)
      local orientation = tonumber(monitor.transform) or 0
      local angle = ({ [0] = "0°", [1] = "90°", [2] = "180°", [3] = "270°",
        [4] = "0°", [5] = "90°", [6] = "180°", [7] = "270°" })[orientation] or "0°"
      local labels = {
        ui.label({ text = m.name, fontSize = 12, maxLines = 1, maxWidth = w - 10,
          color = picked and "on_primary_container" or "on_surface" }),
        ui.label({ text = details, fontSize = 9, maxLines = 1, maxWidth = w - 10,
          color = picked and "on_primary_container" or "on_surface_variant" }),
      }
      if orientation ~= 0 then
        local orientationText = orientation >= 4 and tr("reflected") or tr("rotation")
        table.insert(labels, ui.label({ text = orientationText .. " " .. angle, fontSize = 9,
          maxLines = 1, maxWidth = w - 10, color = picked and "on_primary_container" or "on_surface_variant" }))
      end
      children = { ui.column({ gap = 2, align = "center" }, labels) }
    end
    table.insert(tiles, ui.row({ key = m.name, width = w, height = h,
      translateX = (m.x - left) * scale, translateY = (m.y - top) * scale - columnOffset,
      fill = picked and "primary_container" or "surface_container_high", clip = true, radius = 4,
      border = picked and "primary" or "outline_variant", borderWidth = 1, align = "center",
      justify = "center" }, children))
    columnOffset += h
  end
  return ui.column({ align = "center", paddingV = 4 }, {
    ui.column({ align = "start", clip = true, width = (right - left) * scale,
      height = (bottom - top) * scale }, tiles),
  })
end

local function button(key, variant, fn, enabled)
  local text = tr(key)
  local properties = { key = key, text = text, controlSize = "sm", variant = variant,
    onClick = fn, enabled = enabled ~= false }
  if key == "save" then
    -- The footer stays on one line. Size this action from the active locale so
    -- Spanish labels keep breathing room without hard-coding English widths.
    properties.width = math.max(152, math.ceil(#text * 7 + 34))
    properties.fontSize = 13
  end
  return ui.button(properties)
end

local function picker(key, names, current, change)
  local index = table.find(names, current)
  return ui.column({ gap = 4, flexGrow = 1, align = "stretch" }, {
    ui.label({ text = tr(key), fontSize = 12, color = "on_surface_variant" }),
    ui.select({ key = key, options = names, selectedIndex = (index or 1) - 1, controlSize = "sm",
      onChange = function(position) change(names[tonumber(position or 0) + 1]); render() end }),
  })
end

local function displayModes(monitor)
  local modes = {}
  for _, mode in ipairs(monitor.availableModes or {}) do table.insert(modes, mode) end
  if #modes == 0 then table.insert(modes, monitor.mode) end
  if not table.find(modes, monitor.mode) then table.insert(modes, monitor.mode) end
  table.sort(modes)
  return modes
end

local function displayScales(monitor)
  local values = { "1", "1.25", "1.5", "1.75", "2" }
  local current = tostring(monitor.scale)
  if not table.find(values, current) then table.insert(values, current) end
  table.sort(values, function(a, b) return tonumber(a) < tonumber(b) end)
  return values
end

local function displayTransforms(monitor)
  return { "0 · Normal", "1 · 90°", "2 · 180°", "3 · 270°",
    "4 · Flip", "5 · Flip 90°", "6 · Flip 180°", "7 · Flip 270°" }
end

local function transformValue(label)
  return string.match(tostring(label), "^(%d+)") or "0"
end

function render()
  local body, actions = {}, {}
  if not snapshot then
    table.insert(body, ui.label({ text = notice or tr("reading"), maxLines = 2 }))
  else
    local names = {}
    for name in pairs(snapshot.monitors) do table.insert(names, name) end
    table.sort(names)
    if not snapshot.monitors[target or ""] then target = names[2] or names[1] end
    if not snapshot.monitors[anchor or ""] or anchor == target then
      anchor = names[1] ~= target and names[1] or names[2]
    end
    local selected = snapshot.monitors[target]
    local modes, scales, transforms = displayModes(selected), displayScales(selected), displayTransforms(selected)
    if not table.find(modes, settingsMode or "") then settingsMode = selected.mode end
    if not table.find(scales, settingsScale or "") then settingsScale = tostring(selected.scale) end
    local transformFound = false
    for _, value in ipairs(transforms) do
      if transformValue(value) == tostring(selected.transform) then transformFound = true; break end
    end
    if not transformFound then settingsTransform = transforms[selected.transform + 1] end
    local diagram = map(names)
    if diagram then table.insert(body, diagram) end
    if snapshot.pending then
      table.insert(body, ui.label({ text = tr("keep_prompt") .. " " .. tostring(snapshot.remaining) .. " s",
        fontSize = 13, fontWeight = "bold", maxLines = 2 }))
      table.insert(actions, button("revert", "outline", function() request("revert") end, not busy))
      table.insert(actions, button("keep", "primary", function() request("keep") end, not busy and snapshot.remaining > 0))
    elseif #names > 1 then
      table.insert(body, ui.separator({ color = "outline_variant" }))
      table.insert(body, ui.row({ gap = 12, align = "stretch" }, {
        picker("move", names, target, function(name)
          target = name
          settingsMode, settingsScale, settingsTransform = nil, nil, nil
        end),
        picker("relative_to", names, anchor, function(name) if name ~= target then anchor = name end end),
      }))
      local choices = {}
      for _, side in ipairs(directions) do
        table.insert(choices, button(side, side == direction and "secondary" or "ghost", function()
          direction = side
          render()
        end))
      end
      table.insert(body, ui.row({ gap = 3, align = "center" }, choices))
      table.insert(body, ui.row({ gap = 8, align = "center" }, {
        ui.label({ text = tr("offset"), fontSize = 12, flexGrow = 1 }),
        ui.input({ key = "offset", value = offset, width = 90, controlSize = "sm",
          onChange = function(value) offset = value end }),
      }))
      if snapshot.undo then table.insert(actions, button("undo", "ghost", function() request("revert") end, not busy)) end
      table.insert(actions, button("preview", "ghost", function()
        request("preview", snapshot.layout, target, anchor, direction, offset)
      end, not busy and anchor ~= nil))
    else
      table.insert(body, ui.label({ text = tr("single"), fontSize = 12, maxLines = 2 }))
    end
    if not snapshot.pending then
      table.insert(body, ui.separator({ color = "outline_variant" }))
      table.insert(body, ui.label({ text = tr("native_settings"), fontSize = 13,
        fontWeight = "bold", maxLines = 1 }))
      table.insert(body, ui.row({ gap = 8, align = "stretch" }, {
        picker("mode", modes, settingsMode, function(value) settingsMode = value end),
        picker("scale", scales, settingsScale, function(value) settingsScale = value end),
        picker("transform", transforms, settingsTransform, function(value) settingsTransform = value end),
      }))
      table.insert(body, ui.label({ text = tr("native_settings_hint"), fontSize = 11,
        color = "on_surface_variant", maxLines = 3 }))
      table.insert(body, ui.row({ gap = 8, justify = "end", align = "center" }, {
        button("apply_settings", "secondary", function()
          request("preview_settings", snapshot.layout, target, settingsMode, settingsScale,
            transformValue(settingsTransform))
        end, not busy and settingsMode ~= nil and settingsScale ~= nil and settingsTransform ~= nil),
      }))
    end
    if snapshot.saved then
      table.insert(body, ui.label({ text = tr("saved") .. (snapshot.saved_active and " · " .. tr("current") or ""),
        fontSize = 12, color = "secondary", maxLines = 1 }))
    end
    if notice then table.insert(body, ui.label({ text = notice, fontSize = 12, color = "error", maxLines = 3 })) end
  end
  table.insert(actions, 1, button("refresh", "ghost", function() request("status") end, not busy))
  if snapshot and not snapshot.pending then
    table.insert(actions, button("save", "primary", function() request("save") end, not busy))
    if snapshot.saved and not snapshot.saved_active then
      table.insert(actions, button("restore_saved", "secondary", function() request("restore_saved") end,
        not busy))
    end
  end
  panel.render(ui.column({ gap = 9, padding = 16, align = "stretch", flexGrow = 1 }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.label({ text = tr("title"), fontSize = 24, fontWeight = "bold", flexGrow = 1 }),
      snapshot and ui.label({ text = tr(snapshot.pending and "preview_active" or "current"),
        fontSize = 12, color = "on_surface_variant" }) or ui.box({ width = 1 }),
      ui.button({ glyph = "close", tooltip = tr("dismiss"), variant = "ghost", controlSize = "sm",
        onClick = function() panel.close() end }),
    }),
    ui.scroll({ flexGrow = 1, align = "stretch", gap = 8 }, body),
    ui.separator({ color = "outline_variant/0.55" }),
    ui.row({ gap = 8, align = "center", justify = "end" }, actions),
  }))
end

function onOpen()
  generation += 1
  open, busy = true, false
  snapshot, notice, target, anchor, direction, offset = nil, nil, nil, nil, "right", "0"
  settingsMode, settingsScale, settingsTransform = nil, nil, nil
  render()
  request("status")
end

function onClose()
  open = false
  generation += 1
  panel.setWantsSecondTicks(false)
end

function update()
  if open and snapshot and snapshot.pending then request("status") end
end
