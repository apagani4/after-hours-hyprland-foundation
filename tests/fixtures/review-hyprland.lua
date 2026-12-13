-- Minimal nested test compositor. No host configuration or startup commands.
hl.monitor({ output = "", mode = "1366x768", position = "auto", scale = 1 })
hl.config({
    xwayland = { enabled = false },
    misc = {
        disable_hyprland_logo = true,
        disable_watchdog_warning = 1,
        force_default_wallpaper = 0,
    },
    general = { gaps_in = 5, gaps_out = 8, border_size = 2,
        ["col.active_border"] = "rgba(91b8afe6)", ["col.inactive_border"] = "rgba(354849e6)" },
    decoration = { rounding = 8 },
    animations = { enabled = false },
})
