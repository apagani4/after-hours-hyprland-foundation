-- Small, pointer-first bar control for the original After Hours theme panel.
-- It opens a panel; it does not take keyboard focus or create a second settings UI.

barWidget.render(ui.button({
  glyph = "palette",
  variant = "ghost",
  tooltip = "After Hours themes",
  onClick = function()
    noctalia.togglePanel("after-hours/ambient-instrument:theme_picker_panel")
  end,
}))
