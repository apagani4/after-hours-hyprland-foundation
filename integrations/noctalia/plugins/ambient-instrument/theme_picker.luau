barWidget.render(ui.button({
  glyph = "palette",
  text = "Studio",
  variant = "ghost",
  tooltip = noctalia.tr("studio.tooltip"),
  onClick = function()
    noctalia.togglePanel("after-hours/ambient-instrument:theme_picker_panel")
  end,
}))
