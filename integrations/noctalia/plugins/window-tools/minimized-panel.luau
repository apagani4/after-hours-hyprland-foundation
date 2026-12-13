local windows = {}
local selected = 1

local function decode(value)
  local data = type(value) == "string" and noctalia.json.decode(value) or nil
  return type(data) == "table" and data or {}
end

local function iconFor(class)
  local path = type(class) == "string" and noctalia.appIconPath(class, 28) or nil
  if path then return ui.image({ path = path, width = 28, height = 28, fit = "contain" }) end
  return ui.glyph({ name = "app-window", size = 24, color = "on_surface_variant" })
end

local function send(action, address)
  local args = { "noctalia", "msg", "plugin", "after-hours/window-tools:minimize", "all", action }
  if address then table.insert(args, address) end
  noctalia.runAsync(args, function(result)
    if result.exitCode ~= 0 then noctalia.notify(noctalia.tr("window_tools.title"), noctalia.tr("window_tools.unavailable")) end
  end)
end

local function title(window)
  return window.title ~= "" and window.title or window.class
end

local function render()
  local rows = {}
  for index, window in ipairs(windows) do
    table.insert(rows, ui.row({ key = window.address, gap = 11, align = "center", paddingH = 10,
      paddingV = 9, radius = 8, fill = index == selected and "secondary_container" or "surface_container_high",
      onClick = function() selected = index; render() end }, {
        iconFor(window.class),
        ui.column({ flexGrow = 1, gap = 2, align = "start" }, {
          ui.label({ text = title(window), color = index == selected and "on_secondary_container" or "on_surface",
            fontWeight = "medium", maxLines = 1 }),
          ui.label({ text = (window.originWorkspace ~= "" and window.originWorkspace or "Workspace unknown")
              .. (window.originMonitor ~= "" and " · " .. window.originMonitor or ""),
            color = "on_surface_variant", fontSize = 11, maxLines = 1 }),
        }),
        ui.button({ glyph = "arrow-back-up", variant = "ghost", controlSize = "sm",
          tooltip = noctalia.tr("window_tools.restore"), onClick = function() send("restore", window.address) end }),
      }))
  end
  local body = #rows > 0 and ui.scroll({ key = "minimized-list", flexGrow = 1, gap = 7 }, rows)
    or ui.column({ flexGrow = 1, align = "center", justify = "center", gap = 8 }, {
      ui.glyph({ name = "arrows-diagonal-minimize-2", size = 30, color = "on_surface_variant" }),
      ui.label({ text = noctalia.tr("window_tools.empty"), color = "on_surface_variant" }),
    })
  panel.render(ui.column({ flexGrow = 1, gap = 12, padding = 14 }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.label({ text = noctalia.tr("window_tools.title"), fontSize = 18, fontWeight = "bold", flexGrow = 1 }),
      #windows > 1 and ui.button({ text = noctalia.tr("window_tools.restore_all"), variant = "outline",
        controlSize = "sm", onClick = function() send("restore-all"); panel.close() end }) or ui.box({ width = 1 }),
      ui.button({ glyph = "close", variant = "ghost", controlSize = "sm",
        tooltip = noctalia.tr("window_tools.close"), onClick = function() panel.close() end }),
    }),
    body,
    ui.label({ text = noctalia.tr("window_tools.hint"), color = "on_surface_variant", fontSize = 11, maxLines = 2 }),
  }))
end

windows = decode(noctalia.state.get("windows"))
noctalia.state.watch("windows", function(value)
  windows = decode(value)
  if selected > #windows then selected = math.max(1, #windows) end
  render()
end)

function onOpen()
  windows = decode(noctalia.state.get("windows"))
  selected = 1
  render()
end

function onKey(key, pressed)
  if not pressed or #windows == 0 then return end
  if key == "up" then selected = math.max(1, selected - 1); render()
  elseif key == "down" then selected = math.min(#windows, selected + 1); render()
  elseif key == "Return" then send("restore", windows[selected].address); panel.close() end
end
