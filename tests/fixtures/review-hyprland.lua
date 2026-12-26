-- Minimal nested test compositor. No host configuration or startup commands.
hl.monitor({ output = "", mode = "1366x768", position = "auto", scale = 1 })
hl.config({
    -- Start nested Xwayland only after the compositor has replaced the
    -- Aquamarine parent socket with its own private WAYLAND_DISPLAY.
    xwayland = { enabled = os.getenv("AH_REVIEW_XWAYLAND") == "2" },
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
_G.after_hours_alt_tab_callback = function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = true }))
end
_G.after_hours_alt_shift_tab_callback = function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
end
_G.after_hours_alt_tab_handle = hl.bind("ALT + TAB", _G.after_hours_alt_tab_callback,
    { description = "After Hours baseline Alt+Tab" })
_G.after_hours_alt_shift_tab_handle = hl.bind("ALT + SHIFT + TAB", _G.after_hours_alt_shift_tab_callback,
    { description = "After Hours baseline Alt+Shift+Tab" })
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
for _, key in ipairs({ "left", "right", "up", "down" }) do
    hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = key }))
end
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window" })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window" })
local capture_marker = os.getenv("AH_REVIEW_RUNTIME") .. "/capture-super-shift-s-ran"
assert(capture_marker:match("^/tmp/ah%-review%.[%w]+/[a-z%-]+$"), "Unsafe review marker path")
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("touch " .. capture_marker), { description = "Synthetic screenshot" })
hl.bind("SUPER + SHIFT + S", hl.dsp.window.move({ workspace = "special:review-capture" }),
    { description = "Synthetic special workspace conflict" })
_G.after_hours_super_tab_callback = function()
    local marker = os.getenv("AH_REVIEW_RUNTIME") .. "/base-super-tab-ran"
    assert(marker:match("^/tmp/ah%-review%.[%w]+/[a-z%-]+$"), "Unsafe review marker path")
    if os.getenv("AH_REVIEW_OWNER_SUPER_TAB_BRIDGE") == "1" then
        local runtime = os.getenv("AH_REVIEW_TEST_NOCTALIA")
        assert(runtime and runtime:match("^/[%w%._/-]+/noctalia$"), "Missing isolated staged Noctalia CLI")
        hl.dispatch(hl.dsp.exec_cmd(runtime .. " msg panel-toggle after-hours/ambient-instrument:spatial_overview"))
    end
    hl.dispatch(hl.dsp.exec_cmd("touch " .. marker))
end
_G.after_hours_super_tab_handle = hl.bind("SUPER + TAB", _G.after_hours_super_tab_callback,
    { description = "After Hours baseline overview" })
