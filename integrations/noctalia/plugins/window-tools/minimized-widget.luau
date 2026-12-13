local windows = {}

local function decode(value)
  local data = type(value) == "string" and noctalia.json.decode(value) or nil
  return type(data) == "table" and data or {}
end

local function render()
  local count = #windows
  barWidget.render(ui.button({
    visible = count > 0,
    glyph = "arrows-diagonal-minimize-2",
    text = tostring(count),
    variant = "ghost",
    tooltip = noctalia.tr("window_tools.widget.tooltip"),
    onClick = function() noctalia.togglePanel("after-hours/window-tools:minimized_panel") end,
  }))
end

windows = decode(noctalia.state.get("windows"))
noctalia.state.watch("windows", function(value)
  windows = decode(value)
  render()
end)
render()
