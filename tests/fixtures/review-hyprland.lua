-- Minimal nested test compositor. No host configuration or startup commands.
hl.monitor({ output = "", mode = "1366x768", position = "auto", scale = 1 })
hl.config({
    xwayland = { enabled = os.getenv("AH_REVIEW_XWAYLAND") == "1" },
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
hl.bind("ALT + TAB", hl.dsp.window.cycle_next({ next = true }))
hl.bind("ALT + SHIFT + TAB", hl.dsp.window.cycle_next({ next = false }))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window" })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window" })
_G.after_hours_super_tab_callback = function()
    hl.dispatch(hl.dsp.exec_cmd("true"))
end
_G.after_hours_super_tab_handle = hl.bind("SUPER + TAB", _G.after_hours_super_tab_callback)
