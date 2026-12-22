local snapshot, notice, target, anchor, direction, offset
local settingsMode, settingsScale, settingsTransform
local open, busy, generation = false, false, 0
local directions = { "left", "right", "above", "below" }
local fineOpen = false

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

local function transformValue(label)
  return string.match(tostring(label), "^(%d+)") or "0"
end

local function relativePlacement()
  if not snapshot or not target or not anchor or target == anchor then return nil end
  local moving, fixed = snapshot.monitors[target], snapshot.monitors[anchor]
  local displacement = tonumber(offset)
  if not moving or not fixed or not displacement or displacement % 1 ~= 0 then return nil end
  local mw, mh = size(moving)
  local fw, fh = size(fixed)
  local x, y
  if direction == "right" then x, y = fixed.x + fw, fixed.y + displacement
  elseif direction == "left" then x, y = fixed.x - mw, fixed.y + displacement
  elseif direction == "below" then x, y = fixed.x + displacement, fixed.y + fh
  elseif direction == "above" then x, y = fixed.x + displacement, fixed.y - mh
  else return nil end
  local valid = true
  for name, monitor in pairs(snapshot.monitors) do
    if name ~= target then
      local w, h = size(monitor)
      if not (x + mw <= monitor.x or x >= monitor.x + w
          or y + mh <= monitor.y or y >= monitor.y + h) then
        valid = false
        break
      end
    end
  end
  return { x = x, y = y, w = mw, h = mh, monitor = moving, valid = valid }
end

local function hasDraft(names, selected)
  if not selected then return false end
  if settingsMode ~= selected.mode or tonumber(settingsScale) ~= tonumber(selected.scale)
      or tonumber(transformValue(settingsTransform)) ~= tonumber(selected.transform) then
    return true
  end
  if #names <= 1 then return false end
  local proposal = relativePlacement()
  local current = snapshot.monitors[target or ""]
  return not proposal or not proposal.valid or not current
      or proposal.x ~= current.x or proposal.y ~= current.y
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
  local proposal = relativePlacement()
  local drawProposal = proposal and proposal.valid
      and (proposal.x ~= proposal.monitor.x or proposal.y ~= proposal.monitor.y)
  if drawProposal then
    left, top = math.min(left, proposal.x), math.min(top, proposal.y)
    right, bottom = math.max(right, proposal.x + proposal.w), math.max(bottom, proposal.y + proposal.h)
  end
  -- Keep enough room for the direction controls and fine adjustment on short
  -- outputs while retaining readable labels inside the monitor tiles.
  local scale = math.min(458 / math.max(1, right - left), 94 / math.max(1, bottom - top))
  local tiles, columnOffset = {}, 0
  for _, m in ipairs(entries) do
    local w, h = m.w * scale, m.h * scale
    local picked = m.name == target
    local children = {}
    if w >= 60 and h >= 30 then
      local monitor = m.monitor
      local details = string.format("%d×%d", monitor.width, monitor.height)
      local frequency = string.format("%g Hz", monitor.refreshRate)
      local orientation = tonumber(monitor.transform) or 0
      local angle = ({ [0] = "0°", [1] = "90°", [2] = "180°", [3] = "270°",
        [4] = "0°", [5] = "90°", [6] = "180°", [7] = "270°" })[orientation] or "0°"
      local labels = {
        ui.label({ text = m.name, fontSize = 12, maxLines = 1, maxWidth = w - 10,
          color = picked and "on_primary_container" or "on_surface" }),
        ui.label({ text = details, fontSize = 9, maxLines = 1, maxWidth = w - 10,
          color = picked and "on_primary_container" or "on_surface_variant" }),
      }
      table.insert(labels, ui.label({ text = frequency, fontSize = 9, maxLines = 1,
        maxWidth = w - 10, color = picked and "on_primary_container" or "on_surface_variant" }))
      if orientation ~= 0 and h >= 58 then
        local orientationText = orientation >= 4 and tr("reflected") or tr("rotation")
        table.insert(labels, ui.label({ text = orientationText .. " " .. angle, fontSize = 9,
          maxLines = 1, maxWidth = w - 10, color = picked and "on_primary_container" or "on_surface_variant" }))
      end
      children = { ui.column({ gap = 2, align = "center" }, labels) }
    end
    local tile = ui.row({ key = "display-tile:" .. m.name, width = w, height = h,
      fill = picked and "primary_container" or "surface_container_high", clip = true, radius = 4,
      border = picked and "primary" or "outline_variant", borderWidth = 1, align = "center",
      justify = "center" }, children)
    local frame = {
      ui.dragSource({ key = "display-source:" .. m.name, dragType = "display",
        payload = m.name, previewAncestor = 0, width = w, height = h,
        enabled = #entries > 1 and not snapshot.pending and not busy,
        tooltip = tr("drag_monitor"), onClick = function()
          target = m.name
          settingsMode, settingsScale, settingsTransform = nil, nil, nil
          render()
        end }, { tile }),
    }
    if #entries > 1 then
      local edge = math.max(6, math.min(12, math.min(w, h) * 0.1))
      local function zone(side, width, height, translateX, translateY)
        table.insert(frame, ui.dropZone({ key = "display-drop:" .. m.name .. ":" .. side,
          accepts = { "display" }, value = m.name .. "|" .. side, onDrop = "onDisplayDrop",
          width = width, height = height, translateX = translateX, translateY = translateY,
          fill = "primary/0.08", hitSlop = 14,
          enabled = not snapshot.pending and not busy }))
      end
      zone("left", edge, h, 0, -h)
      zone("right", edge, h, w - edge, -2 * h)
      zone("above", w, edge, 0, -3 * h)
      zone("below", w, edge, 0, -2 * h - 2 * edge)
    end
    table.insert(tiles, ui.column({ key = "display-frame:" .. m.name, width = w, height = h,
      translateX = (m.x - left) * scale, translateY = (m.y - top) * scale - columnOffset,
      align = "start", gap = 0, clip = true }, frame))
    columnOffset += h
  end
  if drawProposal then
    local w, h = proposal.w * scale, proposal.h * scale
    table.insert(tiles, ui.row({ key = "display-proposal", width = w, height = h,
      translateX = (proposal.x - left) * scale,
      translateY = (proposal.y - top) * scale - columnOffset,
      fill = "secondary_container/0.55", border = "secondary", borderWidth = 1,
      radius = 4, align = "center", justify = "center", clip = true }, {
        ui.column({ gap = 2, align = "center" }, {
          ui.label({ text = tr("planned_position"), fontSize = 9, maxLines = 1,
            maxWidth = w - 8, color = "on_secondary_container" }),
          ui.label({ text = target .. " · " .. tr(direction), fontSize = 9,
            maxLines = 1, maxWidth = w - 8, color = "on_secondary_container" }),
        }),
      }))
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

function onDisplayDrop(payload, dropValue)
  if not snapshot or busy or snapshot.pending or type(payload) ~= "string" then return end
  local fixed, side = string.match(tostring(dropValue or ""), "^(.-)|([a-z]+)$")
  if not snapshot.monitors[payload] or not fixed or not snapshot.monitors[fixed]
      or payload == fixed or not table.find(directions, side) then return end
  target, anchor, direction, offset = payload, fixed, side, "0"
  render()
  request("preview", snapshot.layout, target, anchor, direction, offset)
end

function render()
  local body, actions, headerState = {}, {}, nil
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
    if not table.find(transforms, settingsTransform or "") then
      settingsTransform = transforms[selected.transform + 1]
    end
    headerState = snapshot.pending and "preview_active"
        or hasDraft(names, selected) and "draft" or "current"
    local diagram = map(names)
    if diagram then table.insert(body, diagram) end
    if #names > 1 then
      table.insert(body, ui.label({ text = tr("drag_hint"), fontSize = 10,
        color = "on_surface_variant", maxLines = 2 }))
    end
    if snapshot.pending then
      table.insert(body, ui.label({ text = tr("keep_prompt") .. " " .. tostring(snapshot.remaining) .. " s",
        fontSize = 13, fontWeight = "bold", maxLines = 2 }))
    elseif #names > 1 then
      table.insert(body, ui.separator({ color = "outline_variant" }))
      table.insert(body, ui.row({ gap = 12, align = "stretch" }, {
        picker("move", names, target, function(name)
          target = name
          settingsMode, settingsScale, settingsTransform = nil, nil, nil
        end),
        picker("relative_to", names, anchor, function(name) if name ~= target then anchor = name end end),
      }))
      table.insert(body, ui.row({ justify = "end", align = "center" }, {
        button("swap", "outline", function()
          request("swap", snapshot.layout, target, anchor)
        end, not busy and anchor ~= nil),
      }))
      local choices = {}
      for _, side in ipairs(directions) do
        table.insert(choices, button(side, side == direction and "secondary" or "ghost", function()
          direction = side
          render()
        end))
      end
      table.insert(body, ui.row({ gap = 3, align = "center" }, choices))
      table.insert(body, ui.row({ justify = "start", align = "center" }, {
        ui.button({ key = "fine-toggle", text = tr(fineOpen and "fine_close" or "fine_open"),
          variant = "ghost", controlSize = "sm", onClick = function()
            fineOpen = not fineOpen
            render()
          end }),
      }))
      if fineOpen then
        table.insert(body, ui.row({ gap = 8, align = "center" }, {
          ui.label({ text = tr("offset"), fontSize = 12, flexGrow = 1 }),
          ui.input({ key = "offset", value = offset, width = 90, controlSize = "sm",
            onChange = function(value) offset = value; render() end }),
        }))
      end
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
      if not snapshot.saved_active and not snapshot.pending then
        table.insert(body, ui.row({ justify = "end", align = "center" }, {
          button("restore_saved", "secondary", function() request("restore_saved") end, not busy),
        }))
      end
    end
    if notice then table.insert(body, ui.label({ text = notice, fontSize = 12, color = "error", maxLines = 3 })) end
  end
  if snapshot and snapshot.pending then
    table.insert(actions, button("revert", "outline", function() request("revert") end, not busy))
    table.insert(actions, button("keep", "primary", function() request("keep") end,
      not busy and snapshot.remaining > 0))
  elseif snapshot then
    if snapshot.undo then table.insert(actions, button("undo", "ghost", function() request("revert") end, not busy)) end
    table.insert(actions, button("preview", "ghost", function()
      request("preview", snapshot.layout, target, anchor, direction, offset)
    end, not busy and anchor ~= nil))
    table.insert(actions, button("save", "primary", function() request("save") end, not busy))
  end
  panel.render(ui.column({ gap = 7, padding = 16, align = "stretch", flexGrow = 1 }, {
    ui.row({ gap = 8, align = "center" }, {
      ui.label({ text = tr("title"), fontSize = 24, fontWeight = "bold", flexGrow = 1 }),
      snapshot and ui.label({ text = tr(headerState),
        fontSize = 12, color = "on_surface_variant" }) or ui.box({ width = 1 }),
      ui.button({ glyph = "refresh", tooltip = tr("refresh"), variant = "ghost", controlSize = "sm",
        enabled = not busy, onClick = function() request("status") end }),
      ui.button({ glyph = "close", tooltip = tr("dismiss"), variant = "ghost", controlSize = "sm",
        onClick = function() panel.close() end }),
    }),
    ui.scroll({ flexGrow = 1, align = "stretch", gap = 6 }, body),
    ui.separator({ color = "outline_variant/0.55" }),
    ui.row({ gap = 8, align = "center", justify = "end" }, actions),
  }))
end

function onOpen()
  generation += 1
  open, busy = true, false
  fineOpen = false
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
