local label = noctalia.tr("tools.tile")

shortcut.setLabel(label)
shortcut.setIcon("layout-grid", "layout-grid")
shortcut.setActive(false)
shortcut.setEnabled(true)

function onClick()
  noctalia.togglePanel("after-hours/ambient-instrument:desktop_tools_panel")
end
