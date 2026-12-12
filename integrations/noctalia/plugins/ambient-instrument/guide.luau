-- After Hours everyday field guide entry for Noctalia 5.6.
--
-- The widget is intentionally small. It exposes a plainly labelled route to
-- the guide without duplicating Noctalia's launcher or Settings surfaces.

barWidget.render(ui.button({
  glyph = "help-contents",
  text = "Guide",
  variant = "ghost",
  tooltip = "Open the After Hours field guide",
  onClick = function()
    noctalia.togglePanel("after-hours/ambient-instrument:guide_panel")
  end,
}))
