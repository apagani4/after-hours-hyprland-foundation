-- Host adaptation example. Do not load this automatically on other machines.
-- Replace output names after inspecting `hyprctl monitors all`.
return {
    monitors = {
        { output = "DP-1", mode = "1920x1080@74.97", position = "0x0", scale = 1, vrr = 0 },
        { output = "DP-3", mode = "1920x1080@143.98", position = "1920x0", scale = 1, vrr = 2 },
    },
    primary = "DP-3",
}
