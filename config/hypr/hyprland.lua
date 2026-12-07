-- Portable baseline. Host monitor rules belong in a local hardware profile.
-- This file is intentionally conservative; it is not the final art-directed UI.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.config({
    general = { gaps_in = 5, gaps_out = 16, border_size = 2, layout = "dwindle" },
    decoration = { rounding = 8, active_opacity = 1.0, inactive_opacity = 1.0 },
    misc = { force_default_wallpaper = -1 },
})
hl.bind("SUPER + Q", hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + E", hl.dsp.exec_cmd("dolphin"))
hl.bind("SUPER + R", hl.dsp.exec_cmd("hyprlauncher"))
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
