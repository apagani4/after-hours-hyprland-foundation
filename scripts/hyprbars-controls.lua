-- Optional titlebar controls for the pinned Hyprbars experiment.
--
-- This file is inert until a verified nested Hyprland loads the separately
-- audited Hyprbars .so. It is not an autostart hook and must not be evaluated
-- in the personal compositor. The pinned After Hours Hyprbars build expands
-- {window_address} and {window_pid} from the decoration owner before running
-- each command. window-tools revalidates that exact pair before dispatch.

hl.config({
  plugin = {
    hyprbars = {
      enabled = true,
      bar_height = 32,
      bar_title_enabled = true,
      bar_text_size = 12,
      bar_text_font = "Sans",
      bar_part_of_window = true,
      bar_precedence_over_border = true,
      bar_buttons_alignment = "right",
      bar_button_padding = 6,
      buttons_on_hover = true,
    },
  },
})

local face = "rgba(f7efe3ff)"
local action_helper = "\"${XDG_DATA_HOME:-$HOME/.local/share}/after-hours/private-beta/current/scripts/hyprbars-action.py\""

-- Declaration order is right-to-left: maximize, minimize, close. A 17 px
-- hit target and a 32 px titlebar keep these optional controls legible at 1x.
hl.plugin.hyprbars.add_button({
  bg_color = "rgba(3d6b73ff)", fg_color = face, size = 17, icon = "□",
  action = "python3 " .. action_helper .. " maximize {window_address} {window_pid}",
})
hl.plugin.hyprbars.add_button({
  bg_color = "rgba(8a6f3dff)", fg_color = face, size = 17, icon = "_",
  action = "python3 " .. action_helper .. " minimize {window_address} {window_pid}",
})
hl.plugin.hyprbars.add_button({
  bg_color = "rgba(a94c46ff)", fg_color = face, size = 17, icon = "×",
  action = "python3 " .. action_helper .. " close {window_address} {window_pid}",
})
