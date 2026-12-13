-- After Hours everyday field guide entry for Noctalia 5.6.
--
-- The widget is intentionally small. It exposes a plainly labelled route to
-- the guide without duplicating Noctalia's launcher or Settings surfaces.

barWidget.render(ui.button({
  glyph = "book",
  text = noctalia.tr("guide.bar"),
  variant = "ghost",
  tooltip = noctalia.tr("guide.title"),
  onClick = function()
    noctalia.togglePanel("after-hours/ambient-instrument:guide_panel")
  end,
}))
