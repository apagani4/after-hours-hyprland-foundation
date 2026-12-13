-- After Hours field guide for everyday desktop use.
--
-- This surface is a route map for real Noctalia and Hyprland actions. It does
-- not duplicate Settings, store preferences, or execute user-provided text.
-- Every launched command below is a fixed, reviewed argument list.

local statusText = ""

local function safe(value, fallback)
  if value == nil or tostring(value) == "" then return fallback or "—" end
  return tostring(value)
end

local function closeAndRun(label, argv)
  panel.close()
  noctalia.runAsync(argv, function(result)
    if result.exitCode ~= 0 then
      noctalia.notify("After Hours", label .. " is not available in this session.")
    end
  end)
end

function openLauncher()
  closeAndRun("Launcher", { "noctalia", "msg", "panel-toggle", "launcher" })
end

function openTerminal()
  closeAndRun("Terminal", { "kitty" })
end

function openFiles()
  closeAndRun("Files", { "dolphin" })
end

function openBrowser()
  closeAndRun("Browser", { "firefox" })
end

function openAudio()
  closeAndRun("Audio", { "noctalia", "msg", "panel-toggle", "control-center", "audio" })
end

function openNotifications()
  closeAndRun("Notifications", { "noctalia", "msg", "panel-toggle", "control-center", "notifications" })
end

function openClipboard()
  closeAndRun("Clipboard", { "noctalia", "msg", "panel-toggle", "clipboard" })
end

function openSettings()
  closeAndRun("Settings", { "noctalia", "msg", "settings-open" })
end

function openStudio()
  panel.close()
  noctalia.togglePanel("after-hours/ambient-instrument:theme_picker_panel")
end

function nextWorkspace()
  closeAndRun("Next workspace", { "noctalia", "msg", "workspace-switch", "next" })
end

function previousWorkspace()
  closeAndRun("Previous workspace", { "noctalia", "msg", "workspace-switch", "previous" })
end

function closeFocusedWindow()
  closeAndRun("Close window", { "hyprctl", "dispatch", "hl.dsp.window.close()" })
end

function openWindowSwitcher()
  closeAndRun("Window switcher", { "noctalia", "msg", "window-switcher" })
end

function openSpatialOverview()
  panel.close()
  noctalia.togglePanel("after-hours/ambient-instrument:spatial_overview")
end

function render()
  local compositor = safe(noctalia.compositor.name(), "unknown compositor")
  local bar = safe(noctalia.getSetting("bar.order[0]"), "native bar")
  local dock = safe(noctalia.getSetting("dock.position"), "native dock")
  local theme = safe(noctalia.getSetting("theme.mode"), "system")
  local clipboard = noctalia.getSetting("shell.clipboard_enabled") == true and "available" or "disabled"

  local function sectionTitle(text)
    return ui.label({ text = text, fontSize = 11, fontWeight = "bold", color = "primary" })
  end

  local function action(text, glyph, callback, variant)
    local options = {
      text = text,
      onClick = callback,
      variant = variant or "ghost",
      controlSize = "md",
    }
    -- Only pass glyphs that are part of Noctalia's known theme set. A missing
    -- glyph renders as a warning marker and makes the guide look unfinished.
    if glyph ~= nil then options.glyph = glyph end
    return ui.button(options)
  end

  local function shortcut(key, title, detail)
    return ui.row({ gap = 12, align = "center" }, {
      ui.label({ text = key, fontSize = 11, fontWeight = "bold", color = "primary", width = 116 }),
      ui.label({ text = title, fontSize = 13, color = "on_surface", width = 190 }),
      ui.label({ text = detail, fontSize = 11, color = "on_surface_variant", maxWidth = 250, maxLines = 1 }),
    })
  end

  panel.render(ui.column({ height = 470, gap = 10, padding = 18, align = "stretch" }, {
    ui.row({ gap = 14, align = "center" }, {
      ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
        ui.label({ text = "Field guide", fontSize = 25, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "Start here · everyday actions stay visible", fontSize = 12, color = "on_surface_variant" }),
      }),
      ui.button({ glyph = "close", variant = "ghost", tooltip = "Close field guide", onClick = function() panel.close() end }),
    }),
    ui.column({ fill = "surface_container/0.48", radius = 10, padding = 10, gap = 2, align = "start" }, {
      ui.label({
        text = string.format("%s · %s bar · %s dock", compositor, bar, dock),
        fontSize = 11, color = "on_surface", maxWidth = 600, maxLines = 1,
      }),
      ui.label({
        text = string.format("%s theme · clipboard %s", theme, clipboard),
        fontSize = 11, color = "on_surface_variant", maxWidth = 600, maxLines = 1,
      }),
    }),
    ui.scroll({ height = 286, align = "stretch", key = "field-guide" }, {
      ui.column({ gap = 10, align = "stretch" }, {
        sectionTitle("OPEN"),
        ui.row({ gap = 8, align = "center" }, {
          action("Launcher", "search", "openLauncher", "secondary"),
          action("Terminal", nil, "openTerminal"),
          action("Files", nil, "openFiles"),
          action("Browser", nil, "openBrowser"),
        }),
        ui.separator({ color = "outline_variant/0.45" }),
        sectionTitle("MOVE AND FOCUS"),
        ui.row({ gap = 8, align = "center" }, {
          action("Previous workspace", nil, "previousWorkspace"),
          action("Next workspace", nil, "nextWorkspace"),
          action("Window switcher", nil, "openWindowSwitcher", "secondary"),
        }),
        ui.row({ gap = 8, align = "center" }, {
          action("Workspace overview", nil, "openSpatialOverview", "secondary"),
          action("Close window", "close", "closeFocusedWindow"),
        }),
        ui.separator({ color = "outline_variant/0.45" }),
        sectionTitle("TUNE THE SESSION"),
        ui.row({ gap = 8, align = "center" }, {
          action("Audio", nil, "openAudio"),
          action("Notifications", nil, "openNotifications"),
          action("Clipboard", nil, "openClipboard"),
        }),
        ui.row({ gap = 8, align = "center" }, {
          action("Settings", "settings", "openSettings"),
          action("STUDIO", "palette", "openStudio", "secondary"),
        }),
        ui.separator({ color = "outline_variant/0.45" }),
        sectionTitle("KEYBOARD"),
        shortcut("Super + Space", "Find an application", "Open Launcher"),
        shortcut("Super + Q", "Open a terminal", "Start Kitty"),
        shortcut("Super + E", "Open files", "Start Dolphin"),
        shortcut("Alt + Tab", "Move between windows", "Cycle focus"),
        shortcut("Alt + F4", "Close focused window", "Graceful close"),
        shortcut("Super + F", "Fullscreen", "Toggle focused window"),
        shortcut("Super + 1…0", "Choose a workspace", "Super + Shift moves the window"),
      }),
    }),
    ui.row({ gap = 10, align = "center" }, {
      ui.label({ text = statusText ~= "" and statusText or "The same actions are available from the bar, dock and launcher.", fontSize = 11, color = "on_surface_variant", maxWidth = 500, maxLines = 2, flexGrow = 1 }),
      ui.button({ text = "Settings", variant = "ghost", controlSize = "sm", onClick = "openSettings" }),
    }),
  }))
end

function onOpen(_context)
  statusText = ""
  render()
end

function onConfigChanged()
  render()
end
