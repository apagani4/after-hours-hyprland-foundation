-- Portable baseline. Host monitor rules belong in a local hardware profile.
-- This file is intentionally conservative; it is not the final art-directed UI.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.config({
    general = {
        gaps_in = 7,
        gaps_out = 18,
        border_size = 2,
        layout = "dwindle",
        col = {
            active_border = { colors = { "rgba(f9db9bff)", "rgba(d75b9eff)" }, angle = 45 },
            inactive_border = "rgba(8355ba66)",
        },
    },
    decoration = { rounding = 8, active_opacity = 1.0, inactive_opacity = 1.0 },
    -- Let the optional wallpaper service provide a project background. If it
    -- is absent, Hyprland stays quiet instead of showing its default mascot.
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true },
})
hl.bind("SUPER + Q", hl.dsp.exec_cmd("kitty"))
hl.bind("SUPER + E", hl.dsp.exec_cmd("dolphin"))
hl.bind("SUPER + R", hl.dsp.exec_cmd("hyprlauncher"))
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("swaync-client -t"))
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
