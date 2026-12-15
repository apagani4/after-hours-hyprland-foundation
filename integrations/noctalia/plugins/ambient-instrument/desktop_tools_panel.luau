local function tr(key)
  return noctalia.tr("tools." .. key)
end

local function openPanel(id)
  noctalia.togglePanel("after-hours/ambient-instrument:" .. id)
end

local function openEditor()
  local accepted = noctalia.runAsync({ "noctalia", "msg", "desktop-widgets-edit" }, function(result)
    if result.exitCode == 0 then
      panel.close()
    else
      noctalia.notifyError(tr("widgets"), result.stderr or result.stdout or "Unavailable")
    end
  end)
  if not accepted then
    noctalia.notifyError(tr("widgets"), tr("unavailable"))
  end
end

local function openSettings()
  noctalia.runAsync({ "noctalia", "msg", "settings-open" }, function(result)
    if result.exitCode ~= 0 then noctalia.notifyError(tr("settings"), tr("unavailable")) end
  end)
end

local function openBuiltinPanel(id, context)
  local args = { "noctalia", "msg", "panel-toggle", id }
  if context then table.insert(args, context) end
  local accepted = noctalia.runAsync(args, function(result)
    if result.exitCode ~= 0 then
      noctalia.notifyError(tr(id == "clipboard" and "clipboard" or "system"),
        result.stderr or result.stdout or tr("unavailable"))
    end
  end)
  if not accepted then noctalia.notifyError(tr("system"), tr("unavailable")) end
end

local function tool(key, glyph, detail, callback)
  return ui.row({ gap = 12, paddingV = 8, align = "center" }, {
    ui.glyph({ name = glyph, size = 21, color = "primary" }),
    ui.column({ gap = 3, flexGrow = 1, align = "start" }, {
      ui.label({ text = tr(key), fontSize = 14, fontWeight = "medium", maxLines = 1 }),
      ui.label({ text = tr(detail), fontSize = 11, color = "on_surface_variant", maxLines = 2 }),
    }),
    ui.button({ glyph = "arrow-right", tooltip = tr(key), variant = "ghost",
      controlSize = "sm", onClick = callback }),
  })
end

function render()
  local mode = noctalia.getenv("AFTER_HOURS_NOCTALIA_MODE") or ""
  local modeKey = ({ everyday = "mode_everyday", ambient = "mode_ambient",
    gaming = "mode_gaming" })[mode] or "mode_unknown"
  panel.render(ui.column({ gap = 8, padding = 18, align = "stretch", flexGrow = 1 }, {
    ui.row({ gap = 10, align = "center" }, {
      ui.column({ gap = 3, flexGrow = 1, align = "start" }, {
        ui.label({ text = tr("title"), fontSize = 23, fontWeight = "bold", maxLines = 1 }),
        ui.label({ text = tr("subtitle"), fontSize = 12, color = "on_surface_variant", maxLines = 2 }),
      }),
      ui.button({ glyph = "close", tooltip = tr("close"), variant = "ghost",
        controlSize = "sm", onClick = function() panel.close() end }),
    }),
    ui.separator({ color = "outline_variant" }),
    ui.column({ gap = 2, align = "stretch" }, {
      ui.row({ gap = 8, align = "center" }, {
        ui.label({ text = tr("session_mode"), fontSize = 11, color = "on_surface_variant",
          flexGrow = 1, maxLines = 1 }),
        ui.label({ text = tr(modeKey), fontSize = 11, fontWeight = "medium",
          color = "primary", maxLines = 1 }),
      }),
      ui.label({ text = tr("mode_restart"), fontSize = 10,
        color = "on_surface_variant", maxLines = 1 }),
    }),
    ui.scroll({ flexGrow = 1, gap = 2, align = "stretch" }, {
      tool("widgets", "components", "widgets_tip", openEditor),
      tool("compositions", "layout-grid", "compositions_tip", function() openPanel("desktop_compositions") end),
      tool("displays", "device-desktop", "displays_tip", function() openPanel("displays") end),
      tool("input", "adjustments", "input_tip", function() openPanel("compositor_preferences") end),
      tool("system", "activity-heartbeat", "system_tip", function()
        openBuiltinPanel("control-center", "system")
      end),
      tool("clipboard", "clipboard", "clipboard_tip", function()
        openBuiltinPanel("clipboard")
      end),
      tool("studio", "palette", "studio_tip", function() openPanel("theme_picker_panel") end),
      tool("guide", "book", "guide_tip", function() openPanel("guide_panel") end),
      tool("settings", "settings", "settings_tip", openSettings),
    }),
  }))
end

function onOpen()
  render()
end
