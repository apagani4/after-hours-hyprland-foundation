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
-- Familiar aliases for people arriving from GNOME, KDE or Windows. The
-- compositor dispatcher closes gracefully; it does not kill a process.
hl.bind("ALT + F4", hl.dsp.window.close())
_G.after_hours_alt_tab_callback = function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = true }))
end
_G.after_hours_alt_shift_tab_callback = function()
    hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
end
_G.after_hours_alt_tab_handle = hl.bind("ALT + TAB", _G.after_hours_alt_tab_callback, {
    description = "After Hours baseline Alt+Tab",
})
_G.after_hours_alt_shift_tab_handle = hl.bind("ALT + SHIFT + TAB", _G.after_hours_alt_shift_tab_callback, {
    description = "After Hours baseline Alt+Shift+Tab",
})
hl.bind("SUPER + E", hl.dsp.exec_cmd("dolphin"))
hl.bind("SUPER + R", hl.dsp.exec_cmd("hyprlauncher"))
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("hyprlauncher"))
-- Keep the baseline action available as a callback so the staged session can
-- temporarily replace this one binding and restore it without reloading the
-- user's full compositor configuration.
_G.after_hours_super_tab_callback = function()
    hl.dispatch(hl.dsp.exec_cmd("command -v noctalia >/dev/null 2>&1 && noctalia msg panel-toggle after-hours/ambient-instrument:spatial_overview"))
end
_G.after_hours_super_tab_handle = hl.bind("SUPER + TAB", _G.after_hours_super_tab_callback, {
    description = "After Hours baseline overview",
})
hl.bind("SUPER + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("swaync-client -t"))
-- Native movement stays available for floating clients without convenient
-- client-side decorations; Overview supplies explicit workspace movement.
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window" })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window" })
-- Optional After Hours tools. The installer places these wrappers in the
-- user's local bin directory; the fallback keeps this baseline harmless when
-- the tools were not selected.
hl.bind("PRINT", hl.dsp.exec_cmd("command -v after-hours-capture >/dev/null 2>&1 && after-hours-capture screen"), { locked = true })
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd([[if command -v noctalia >/dev/null 2>&1 && noctalia msg status >/dev/null 2>&1; then noctalia msg screenshot-region; else grim -g "$(slurp)" - | wl-copy; fi]]))
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("command -v after-hours-capture >/dev/null 2>&1 && after-hours-capture ocr"), { locked = true })
for i = 1, 10 do
    local key = i % 10
    hl.bind("SUPER + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Disabled by default. Opt in only with exact `class` values confirmed from
-- `hyprctl clients -j`; eligible true-fullscreen windows move to the first
-- free numeric workspace on their current monitor, without minimizing.
local config_source = debug.getinfo(1, "S").source
local config_file = config_source:sub(1, 1) == "@" and config_source:sub(2) or config_source
local config_dir = config_file:match("^(.*[/\\])") or ""
local configure_game_workspace = dofile(config_dir .. "game-workspace.lua")
configure_game_workspace({
    enabled = false,
    classes = {
        -- Add verified exact classes here, e.g.:
        -- ["gamescope"] = true,
        -- ["steam_app_123456"] = true,
        -- ["rocketleague.exe"] = true,
    },
})
