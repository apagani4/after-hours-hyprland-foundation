barWidget.render(ui.button({
  glyph = "layout-grid",
  variant = "ghost",
  controlSize = "sm",
  tooltip = "Desktop overview",
  onClick = function()
    local layout = noctalia.getConfig("overview_layout")
    local desktop = layout == "desktop_strip" or layout == "lanes"
      or layout == "focus_strip" or layout == "storyboard"
    noctalia.togglePanel("after-hours/ambient-instrument:" .. (desktop and "spatial_overview" or "quick_switcher"))
  end,
}))
