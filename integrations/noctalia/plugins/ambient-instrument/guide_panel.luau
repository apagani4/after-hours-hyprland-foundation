local page, bindings, message = 1, nil, nil
local opening = 0

local function tr(key)
  return noctalia.tr("guide." .. key)
end

local function fail(key)
  message = tr(key)
  render()
end

local function ipc(...)
  local args = { "noctalia", "msg", ... }
  panel.close()
  if not noctalia.runAsync(args, function(result)
    if result.exitCode ~= 0 then noctalia.notify(tr("title"), tr("unavailable")) end
  end) then
    noctalia.notify(tr("title"), tr("unavailable"))
  end
end

local function launch(role)
  local helper = noctalia.getenv("AFTER_HOURS_OPEN_ROLE")
  if not helper or helper == "" then fail("unavailable"); return end
  if not noctalia.runAsync({ helper, role }, function(result)
    if result.exitCode ~= 0 then
      fail("app_missing")
    else
      panel.close()
    end
  end) then fail("app_missing") end
end

local function panelRoute(id)
  noctalia.togglePanel(id)
end

local function openSettings()
  local helper = noctalia.getenv("AFTER_HOURS_SETTINGS_OPEN")
  local args = helper and helper ~= "" and { helper } or { "noctalia", "msg", "settings-open" }
  panel.close()
  if not noctalia.runAsync(args, function(result)
    if result.exitCode ~= 0 then noctalia.notify(tr("title"), tr("unavailable")) end
  end) then
    noctalia.notify(tr("title"), tr("unavailable"))
  end
end

local function action(title, description, glyph, activate, enabled)
  return { title = title, description = description, glyph = glyph, activate = activate, enabled = enabled ~= false }
end

local function actionsFor(index)
  if index == 1 then
    return {
      action("launcher", "launcher_tip", "search", function() panelRoute("launcher") end),
      action("terminal", "terminal_tip", "terminal-2", function() launch("terminal") end),
      action("files", "files_tip", "folders", function() launch("files") end),
      action("browser", "browser_tip", "world", function() launch("browser") end),
    }
  elseif index == 2 then
    return {
      action("overview", "overview_tip", "layout-grid", function()
        local layout = noctalia.getConfig("overview_layout")
        local desktop = layout == "desktop_strip" or layout == "lanes"
          or layout == "focus_strip" or layout == "storyboard"
        panelRoute("after-hours/ambient-instrument:" .. (desktop and "spatial_overview" or "quick_switcher"))
      end),
      action("switch", "switch_tip", "app-window", function() ipc("window-switcher") end),
      action("minimized", "minimized_tip", "arrows-diagonal-minimize-2", function()
        ipc("panel-toggle", "after-hours/window-tools:minimized_panel")
      end),
      action("previous", "previous_tip", "arrow-left", function() ipc("workspace-switch", "previous") end),
      action("next", "next_tip", "arrow-right", function() ipc("workspace-switch", "next") end),
    }
  end
  return {
    action("audio", "audio_tip", "volume", function() ipc("panel-toggle", "control-center", "audio") end),
    action("notifications", "notifications_tip", "bell", function() ipc("panel-toggle", "control-center", "notifications") end),
    action("clipboard", "clipboard_tip", "clipboard", function() panelRoute("clipboard") end,
      noctalia.getSetting("shell.clipboard_enabled") == true),
    action("settings", "settings_tip", "settings", openSettings),
    action("studio", "studio_tip", "palette", function() panelRoute("after-hours/ambient-instrument:theme_picker_panel") end),
    action("displays", "displays_tip", "device-desktop", function()
      panelRoute("after-hours/ambient-instrument:displays")
    end),
    action("compositor", "compositor_tip", "settings-2", function()
      panelRoute("after-hours/ambient-instrument:compositor_preferences")
    end),
  }
end

local function row(item)
  local detail = item.enabled and tr(item.description) or tr("disabled")
  return ui.row({ gap = 13, align = "center", paddingV = 4 }, {
    ui.button({ key = "guide:" .. item.title, text = tr(item.title), glyph = item.glyph, width = 193,
      contentAlign = "start", controlSize = "md",
      variant = "ghost", enabled = item.enabled, onClick = item.activate }),
    ui.label({ text = detail, fontSize = 12, color = "on_surface_variant", flexGrow = 1,
      maxWidth = 260, maxLines = 2 }),
  })
end

local modifiers = { {64, "Super"}, {4, "Ctrl"}, {8, "Alt"}, {1, "Shift"},
  {2, "Caps Lock"}, {16, "Num Lock"}, {32, "Mod3"}, {128, "Mod5"} }

local known = { close = "key_close", cycle_next = "key_cycle", fullscreen = "key_fullscreen",
  focus = "key_focus", move = "key_move", float = "key_float" }

local function chord(bind)
  local parts = {}
  local mask = tonumber(bind.modmask) or 0
  for _, modifier in ipairs(modifiers) do
    if bit32.band(mask, modifier[1]) ~= 0 then table.insert(parts, modifier[2]) end
  end
  local key = bind.key
  if not key or key == "" then
    local code = tonumber(bind.keycode)
    if not code or code <= 0 then return nil end
    key = tr("key_code") .. " " .. code
  end
  table.insert(parts, key)
  return table.concat(parts, " + ")
end

local function parseBindings(binds)
  local result = {}
  for _, bind in ipairs(binds) do
    local command = type(bind.dispatcher) == "string" and bind.dispatcher:match("^HL%.Dispatcher%(([%w_]+)%)$")
    local name = bind.description
    if not name or name == "" then name = command and known[command] and tr(known[command]) end
    local key = not bind.mouse and not bind.catch_all and chord(bind)
    if name and key and #result < 100 then
      if bind.submap and bind.submap ~= "" then name = name .. " · " .. bind.submap end
      table.insert(result, { name = name, key = key })
    end
  end
  return result
end

local function shortcuts()
  if not bindings or #bindings == 0 then
    return { ui.label({ text = tr(bindings and "no_keys" or "loading_keys"), fontSize = 13, maxLines = 3 }) }
  end
  local rows = {}
  for index, bind in ipairs(bindings) do
    table.insert(rows, ui.row({ key = "shortcut:" .. index, gap = 10, paddingV = 4, align = "center" }, {
      ui.label({ text = bind.name, fontSize = 13, flexGrow = 1, maxLines = 2 }),
      ui.label({ text = bind.key, fontSize = 12, fontWeight = "bold", color = "primary", maxLines = 2, maxWidth = 170 }),
    }))
  end
  return rows
end

function render()
  local pages = {}
  for index, key in ipairs({ "applications", "windows", "desktop", "keys" }) do
    table.insert(pages, ui.button({ key = "guide-page:" .. key, text = tr(key),
      variant = page == index and "secondary" or "ghost", controlSize = "sm",
      onClick = function() page, message = index, nil; render() end }))
  end
  local list = {}
  if page == 4 then
    list = shortcuts()
  else
    if page == 3 then
      table.insert(list, ui.column({ gap = 3, paddingV = 3, align = "stretch" }, {
        ui.label({ text = tr("first_steps"), fontSize = 14, fontWeight = "bold" }),
        ui.label({ text = tr("first_steps_modes"), fontSize = 12,
          color = "on_surface_variant", maxLines = 2 }),
        ui.label({ text = tr("first_steps_windows"), fontSize = 12,
          color = "on_surface_variant", maxLines = 3 }),
        ui.label({ text = tr("first_steps_recovery"), fontSize = 12,
          color = "on_surface_variant", maxLines = 3 }),
      }))
      table.insert(list, ui.separator({ color = "outline_variant/0.55" }))
    end
    for index, item in ipairs(actionsFor(page)) do
      if index > 1 then table.insert(list, ui.separator({ color = "outline_variant/0.55" })) end
      table.insert(list, row(item))
    end
  end
  panel.render(ui.column({ gap = 14, padding = 18, align = "stretch", flexGrow = 1 }, {
    ui.row({ gap = 9, align = "center" }, {
      ui.label({ text = tr("title"), fontSize = 26, fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "close", tooltip = tr("dismiss"), variant = "ghost", controlSize = "sm",
        onClick = function() panel.close() end }),
    }),
    ui.row({ gap = 3, align = "center" }, pages),
    message and ui.label({ text = message, fontSize = 12, color = "error", maxLines = 2 }) or ui.box({ height = 1 }),
    ui.scroll({ key = "guide-list:" .. page, flexGrow = 1, gap = 6, align = "stretch" }, list),
  }))
end

function onOpen()
  opening = opening + 1
  local current = opening
  page, bindings, message = 1, nil, nil
  if not noctalia.runAsync({ "hyprctl", "-j", "binds" }, function(result)
    if current ~= opening then return end
    local value = result.exitCode == 0 and noctalia.json.decode(result.stdout or "") or nil
    bindings = value and parseBindings(value) or {}
    if page == 4 then render() end
  end) then bindings = {} end
  render()
end

function onClose()
  opening = opening + 1
end

function onConfigChanged()
  render()
end
