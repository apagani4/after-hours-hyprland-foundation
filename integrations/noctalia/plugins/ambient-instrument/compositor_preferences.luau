-- A small graphical editor for the reversible Hyprland preferences owned by
-- this private After Hours profile. Settings remains authoritative for shell
-- configuration; this panel only edits its explicitly allowlisted options.

local snapshot, draft, notice, previewState
local open, busy, generation = false, false, 0

local function tr(key) return noctalia.tr("compositor." .. key) end

local function copy(source)
  local result = {}
  for key, value in pairs(source or {}) do result[key] = value end
  return result
end

local function changedKeys()
  local keys = {}
  local touchpadKeys = { touchpad_natural_scroll = true, touchpad_tap_to_click = true,
    touchpad_disable_while_typing = true, touchpad_clickfinger_behavior = true }
  for key, value in pairs(draft or {}) do
    local available = not touchpadKeys[key] or (snapshot and snapshot.touchpad_available)
    if available and snapshot and snapshot.values[key] ~= value then keys[key] = value end
  end
  return keys
end

local function sortedKeys(values)
  local keys = {}
  for key in pairs(values or {}) do table.insert(keys, key) end
  table.sort(keys)
  return keys
end

local function setDraft(key, value)
  if busy then return end
  draft[key] = value
  render()
end

local function request(action, payload)
  local helper = noctalia.getenv("AFTER_HOURS_COMPOSITOR_PREFERENCES")
  if type(helper) ~= "string" or helper == "" then
    notice = tr("unavailable")
    render()
    return
  end
  local ticket = generation
  busy = true
  notice = nil
  render()
  local args = { helper, action }
  if payload then table.insert(args, noctalia.json.encode(payload) or "{}") end
  if not noctalia.runAsync(args, function(result)
    if ticket ~= generation or not open then return end
    busy = false
    local response = result.exitCode == 0 and noctalia.json.decode(result.stdout or "") or nil
    if type(response) == "table" and not response.error then
      snapshot = response
      previewState = type(response.preview) == "table" and response.preview or nil
      if action == "status" or action == "apply" or action == "preview"
          or action == "keep" or action == "revert" then
        draft = copy(response.values)
      end
      notice = response.recovered_transaction and #response.recovered_transaction > 0
        and tr("recovered") or nil
    else
      local text = type(response) == "table" and response.error or result.stderr
        or result.stdout or tr("failed")
      notice = tostring(text):sub(1, 200)
      if action ~= "status" then
        -- A conflict or failed write never leaves a stale editable snapshot.
        request("status")
        return
      end
    end
    render()
  end, 6000) then
    return
  end
  busy = false
  notice = tr("unavailable")
  render()
end

local function section(title, description, children)
  local body = {
    ui.label({ text = title, fontSize = 15, fontWeight = "bold", color = "on_surface" }),
  }
  if description and description ~= "" then
    table.insert(body, ui.label({ text = description, fontSize = 11,
      color = "on_surface_variant", maxLines = 2 }))
  end
  table.insert(body, ui.column({ gap = 9, paddingV = 4, align = "stretch" }, children))
  return ui.column({ gap = 6, align = "stretch" }, body)
end

local function row(label, detail, control)
  return ui.row({ gap = 12, align = "center", paddingV = 3 }, {
    ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
      ui.label({ text = label, fontSize = 12, fontWeight = "medium", maxLines = 1 }),
      ui.label({ text = detail, fontSize = 10, color = "on_surface_variant", maxLines = 2 }),
    }),
    control,
  })
end

local function slider(key, min, max, step, format)
  local current = draft[key]
  return ui.column({ gap = 2, width = 164, align = "stretch" }, {
    ui.label({ text = format(current), fontSize = 11, textAlign = "center", color = "on_surface_variant" }),
    ui.slider({ key = "compositor:" .. key, min = min, max = max, step = step,
      value = current, controlSize = "sm", enabled = not busy and not previewState,
      onChange = function(value) draft[key] = math.round(tonumber(value) / step) * step; render() end,
      onDragEnd = function(value) draft[key] = math.round(tonumber(value) / step) * step; render() end }),
  })
end

local function toggle(key)
  return ui.toggle({ key = "compositor:" .. key, checked = draft[key] == true,
    enabled = not busy and not previewState,
    onChange = function(value) setDraft(key, value == "true" or value == true) end })
end

local function textField(key)
  return ui.input({ key = "compositor:" .. key, value = tostring(draft[key] or ""),
    width = 164, controlSize = "sm", enabled = not busy and not previewState,
    onChange = function(value) draft[key] = tostring(value or ""); render() end })
end

local function needsPreview(values)
  for key, value in pairs(values) do
    if key == "keyboard_layout" or key == "keyboard_variant" or key == "keyboard_options"
        or key == "numlock_by_default" or key == "focus_under_fullscreen"
        or key == "mouse_sensitivity" and math.abs(tonumber(value) or 0) >= 0.75
        or key == "scroll_factor" and (tonumber(value) or 0) >= 4 then
      return true
    end
  end
  return false
end

local function select(key, options, labels)
  local selected = table.find(options, draft[key]) or 1
  return ui.select({ key = "compositor:" .. key, options = labels, selectedIndex = selected - 1,
    width = 164, controlSize = "sm", enabled = not busy and not previewState,
    onChange = function(index)
      setDraft(key, options[tonumber(index or 0) + 1] or options[1])
    end })
end

local function action(key, glyph, variant, fn, enabled)
  return ui.button({ key = "compositor-action:" .. key, text = tr(key), glyph = glyph,
    controlSize = "sm", variant = variant, enabled = enabled ~= false and not busy,
    onClick = fn })
end

function render()
  if not snapshot or not draft then
    panel.render(ui.column({ gap = 12, padding = 18, align = "stretch" }, {
      ui.row({ align = "center" }, {
        ui.label({ text = tr("title"), fontSize = 22, fontWeight = "bold", flexGrow = 1 }),
        ui.button({ glyph = "close", tooltip = tr("close"), variant = "ghost",
          controlSize = "sm", onClick = function() panel.close() end }),
      }),
      ui.label({ text = notice or tr("reading"), color = "on_surface_variant", maxLines = 3 }),
    }))
    return
  end

  local pending = changedKeys()
  local pendingCount = #sortedKeys(pending)
  local input = {
    row(tr("sensitivity"), tr("sensitivity_detail"),
      slider("mouse_sensitivity", -1, 1, 0.1, function(v) return string.format("%+.1f", v) end)),
    row(tr("accel_profile"), tr("accel_profile_detail"),
      select("mouse_accel_profile", { "adaptive", "flat" },
        { tr("accel_adaptive"), tr("accel_flat") })),
    row(tr("scroll_factor"), tr("scroll_factor_detail"),
      slider("scroll_factor", 0, 5, 0.1, function(v) return string.format("%.1f×", v) end)),
    row(tr("focus"), tr("focus_detail"),
      select("focus_mode", { 0, 1, 2, 3 },
        { tr("focus_disabled"), tr("focus_follow"), tr("focus_detached"), tr("focus_separate") })),
    row(tr("natural_scroll"), tr("natural_scroll_detail"), toggle("natural_scroll")),
  }
  if snapshot.touchpad_available then
    table.insert(input, row(tr("touchpad_scroll"), tr("touchpad_scroll_detail"),
      toggle("touchpad_natural_scroll")))
    table.insert(input, row(tr("touchpad_tap"), tr("touchpad_tap_detail"),
      toggle("touchpad_tap_to_click")))
    table.insert(input, row(tr("touchpad_typing"), tr("touchpad_typing_detail"),
      toggle("touchpad_disable_while_typing")))
    table.insert(input, row(tr("touchpad_clickfinger"), tr("touchpad_clickfinger_detail"),
      toggle("touchpad_clickfinger_behavior")))
  end

  local keyboard = {
    row(tr("keyboard_layout"), tr("keyboard_layout_detail"), textField("keyboard_layout")),
    row(tr("keyboard_variant"), tr("keyboard_variant_detail"), textField("keyboard_variant")),
    row(tr("keyboard_options"), tr("keyboard_options_detail"), textField("keyboard_options")),
    row(tr("numlock"), tr("numlock_detail"), toggle("numlock_by_default")),
    row(tr("repeat_rate"), tr("repeat_rate_detail"),
      slider("key_repeat_rate", 1, 60, 1, function(v) return tostring(math.floor(v + 0.5)) .. " / s" end)),
    row(tr("repeat_delay"), tr("repeat_delay_detail"),
      slider("key_repeat_delay", 100, 1000, 25,
        function(v) return tostring(math.floor(v + 0.5)) .. " ms" end)),
  }

  local fullscreen = {
    row(tr("focus_under_fullscreen"), tr("focus_under_fullscreen_detail"),
      select("focus_under_fullscreen", { 0, 1, 2 },
        { tr("focus_under_ignore"), tr("focus_under_take_over"), tr("focus_under_exit") })),
  }

  local windows = {
    row(tr("inner_gaps"), tr("inner_gaps_detail"),
      slider("gaps_inner", 0, 40, 1, function(v) return tostring(math.floor(v + 0.5)) .. " px" end)),
    row(tr("outer_gaps"), tr("outer_gaps_detail"),
      slider("gaps_outer", 0, 48, 1, function(v) return tostring(math.floor(v + 0.5)) .. " px" end)),
    row(tr("border_size"), tr("border_size_detail"),
      slider("border_size", 0, 5, 1, function(v) return tostring(math.floor(v + 0.5)) .. " px" end)),
    row(tr("corner_radius"), tr("corner_radius_detail"),
      slider("corner_radius", 0, 24, 1, function(v) return tostring(math.floor(v + 0.5)) .. " px" end)),
    row(tr("shadows"), tr("shadows_detail"), toggle("shadows")),
    row(tr("blur"), tr("blur_detail"), toggle("blur")),
    row(tr("animations"), tr("animations_detail"), toggle("animations")),
  }

  local appliedText = pendingCount > 0
    and (tr("draft_count") .. " · " .. tostring(pendingCount)) or tr("all_applied")
  if previewState then
    appliedText = tr("preview_active") .. " · " .. tostring(previewState.seconds_remaining or 15) .. " s"
  end

  local monitorRows = {}
  for _, monitor in ipairs(snapshot.monitors or {}) do
    local vrr = monitor.vrr_observed == true and tr("vrr_on")
      or monitor.vrr_observed == false and tr("vrr_off") or tr("vrr_unknown")
    table.insert(monitorRows, ui.label({ text = tostring(monitor.name) .. " · " .. vrr,
      fontSize = 11, color = "on_surface_variant", maxLines = 1 }))
  end
  if #monitorRows == 0 then
    table.insert(monitorRows, ui.label({ text = tr("vrr_unknown"), fontSize = 11,
      color = "on_surface_variant", maxLines = 1 }))
  end

  local bindingRows = {
    ui.label({ text = tr("binds_count") .. " · " .. tostring(snapshot.binding_count or 0),
      fontSize = 11, color = "on_surface_variant", maxLines = 1 }),
  }
  local conflicts = snapshot.binding_conflicts or {}
  if #conflicts == 0 then
    table.insert(bindingRows, ui.label({ text = tr("binds_no_conflicts"), fontSize = 11,
      color = "on_surface_variant", maxLines = 1 }))
  else
    for _, conflict in ipairs(conflicts) do
      table.insert(bindingRows, ui.label({ text = tr("binds_conflict") .. " · " .. conflict.chord
        .. " → " .. table.concat(conflict.dispatchers or {}, " / "),
        fontSize = 10, color = "error", maxLines = 2 }))
    end
  end
  for _, binding in ipairs(snapshot.bindings or {}) do
    table.insert(bindingRows, ui.label({ text = binding.chord .. " → " .. binding.dispatcher
      .. (binding.release and " · " .. tr("bind_release") or ""),
      fontSize = 10, color = "on_surface_variant", maxLines = 1 }))
  end
  local body = {
    section(tr("input_section"), tr("input_intro"), input),
    ui.separator({ color = "outline_variant", spacing = 4 }),
    section(tr("keyboard_section"), tr("keyboard_intro"), keyboard),
    ui.separator({ color = "outline_variant", spacing = 4 }),
    section(tr("fullscreen_section"), tr("fullscreen_intro"), fullscreen),
    ui.separator({ color = "outline_variant", spacing = 4 }),
    section(tr("vrr_observed_section"), tr("vrr_policy_limit"), monitorRows),
    ui.separator({ color = "outline_variant", spacing = 4 }),
    section(tr("binds_section"), tr("binds_intro"), bindingRows),
    ui.separator({ color = "outline_variant", spacing = 4 }),
    section(tr("windows_section"), tr("windows_intro"), windows),
  }
  if notice then
    table.insert(body, ui.label({ text = notice, color = "error", fontSize = 11, maxLines = 3 }))
  end

  panel.render(ui.column({ gap = 10, padding = 16, align = "stretch", flexGrow = 1 }, {
    ui.row({ gap = 10, align = "center" }, {
      ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
        ui.label({ text = tr("title"), fontSize = 20, fontWeight = "bold", maxLines = 1 }),
        ui.label({ text = tr("subtitle"), fontSize = 11, color = "on_surface_variant", maxLines = 1 }),
      }),
      ui.label({ text = appliedText, fontSize = 11,
        color = pendingCount > 0 and "tertiary" or "secondary", maxWidth = 140, maxLines = 1 }),
      ui.button({ glyph = "close", tooltip = tr("close"), variant = "ghost",
        controlSize = "sm", onClick = function() panel.close() end }),
    }),
    ui.scroll({ flexGrow = 1, align = "stretch", gap = 12 }, body),
    ui.row({ gap = 8, align = "center", justify = "space_between" }, {
      action("refresh", "refresh", "ghost", function() request("status") end),
      ui.spacer({ flexGrow = 1 }),
      previewState and action("revert_preview", "undo", "outline", function()
        request("revert", { ["token"] = previewState.token })
      end) or action("session_baseline", "rotate-ccw", "ghost", function()
        draft = copy(snapshot.baseline)
        render()
      end, snapshot.session_active),
      previewState and action("keep_preview", "check", "primary", function()
        request("keep", { ["token"] = previewState.token })
      end) or action("discard", "x", "outline", function()
        draft = copy(snapshot.values)
        notice = nil
        render()
      end, pendingCount > 0),
      not previewState and action(needsPreview(pending) and "preview_apply" or "apply", "check", "primary", function()
        local expected = {}
        for key in pairs(pending) do expected[key] = snapshot.values[key] end
        request(needsPreview(pending) and "preview" or "apply", { values = pending, expected = expected })
      end, pendingCount > 0) or ui.spacer({ width = 1 }),
    }),
  }))
end

function onOpen()
  generation += 1
  open, busy = true, false
  snapshot, draft, notice, previewState = nil, nil, nil, nil
  render()
  request("status")
end

function onClose()
  open = false
  generation += 1
end

function update() end
