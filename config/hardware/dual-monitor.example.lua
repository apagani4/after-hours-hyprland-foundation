-- Hardware adaptation example. Do not load this automatically.
-- Replace the output names and modes after inspecting the local session.
return {
    monitors = {
        { output = "PRIMARY_OUTPUT", mode = "preferred", position = "0x0", scale = 1, vrr = 0 },
        { output = "SECONDARY_OUTPUT", mode = "preferred", position = "1920x0", scale = 1, vrr = 0 },
    },
    primary = "PRIMARY_OUTPUT",
}
