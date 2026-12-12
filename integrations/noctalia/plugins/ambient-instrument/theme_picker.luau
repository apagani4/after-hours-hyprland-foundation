barWidget.render(ui.button({
  glyph = "palette",
  text = "Studio",
  variant = "ghost",
  tooltip = "Change colors, wallpaper, bar and dock",
  onClick = function()
    noctalia.togglePanel("after-hours/ambient-instrument:theme_picker_panel")
  end,
}))
