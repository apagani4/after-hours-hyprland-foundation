-- Optional titlebar controls for the pinned Hyprbars experiment.
--
-- This file is inert until a verified nested Hyprland loads the separately
-- audited Hyprbars .so. It is not an autostart hook and must not be evaluated
-- in the personal compositor. The minimize action delegates to the original
-- window-tools service, which validates the active window address and PID.

hl.config({
  plugin = {
    hyprbars = {
      enabled = true,
      bar_height = 26,
      bar_title_enabled = true,
      bar_text_size = 11,
      bar_text_font = "Sans",
      bar_part_of_window = true,
      bar_precedence_over_border = true,
      bar_buttons_alignment = "right",
      bar_button_padding = 4,
      buttons_on_hover = true,
    },
  },
})

local face = "rgba(f7efe3ff)"

-- Declaration order is right-to-left: maximize, minimize, close.
hl.plugin.hyprbars.add_button({
  bg_color = "rgba(3d6b73ff)", fg_color = face, size = 10, icon = "□",
  action = "noctalia msg plugin after-hours/window-tools:minimize all maximize",
})
hl.plugin.hyprbars.add_button({
  bg_color = "rgba(8a6f3dff)", fg_color = face, size = 10, icon = "_",
  action = "noctalia msg plugin after-hours/window-tools:minimize all minimize",
})
hl.plugin.hyprbars.add_button({
  bg_color = "rgba(a94c46ff)", fg_color = face, size = 10, icon = "×",
  action = "noctalia msg plugin after-hours/window-tools:minimize all close",
})
