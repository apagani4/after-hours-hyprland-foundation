barWidget.render(ui.button({
  glyph = "layout-grid",
  variant = "ghost",
  controlSize = "sm",
  tooltip = "Desktop overview",
  onClick = function() noctalia.togglePanel("after-hours/ambient-instrument:spatial_overview") end,
}))
