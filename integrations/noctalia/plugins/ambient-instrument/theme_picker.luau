-- Pointer-first access to After Hours appearance. The current palette is
-- visible in the bar so this is a useful status/control, not an unexplained
-- decorative glyph.

local palette = noctalia.getSetting("theme.custom_palette") or "Theme"

barWidget.render(ui.button({
  glyph = "palette",
  text = palette,
  variant = "ghost",
  tooltip = "Open After Hours appearance studio",
  onClick = function()
    noctalia.togglePanel("after-hours/ambient-instrument:theme_picker_panel")
  end,
}))
