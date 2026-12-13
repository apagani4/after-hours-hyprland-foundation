-- Evaluated only by the explicit experimental session. Keep the compositor's
-- typed values (all four gaps, every color and the precise gradient angle).
return function(action, variant)
    local slot = "__after_hours_window_v1"
    local function same(a, b)
        if a == b then return true end
        if type(a) ~= "table" or type(b) ~= "table" then return false end
        for k, v in pairs(a) do if not same(v, b[k]) then return false end end
        for k in pairs(b) do if a[k] == nil then return false end end
        return true
    end
    local saved = rawget(_G, slot)
    if action == "restore" then
        -- A compositor reload creates a fresh Lua state. Never replay a
        -- previous configuration over one that has since been reloaded.
        if not saved then return end
        assert(saved.version == 1, "Unrecognized window state")
        local restore = {}
        for key, value in pairs(saved.before) do
            if saved.applied == nil or same(hl.get_config(key), saved.applied[key]) then
                restore[key] = value
            end
        end
        if next(restore) then hl.config(restore) end
        rawset(_G, slot, nil)
        return
    end
    assert(action == "apply" and not saved, "A window treatment is already active")
    local viaduct = variant == "viaduct"
    local light = variant == "paper"
    local appearance = {
        ["general.border_size"] = 1,
        ["general.gaps_in"] = viaduct and 6 or 8,
        ["general.gaps_out"] = viaduct and 14 or 16,
        ["general.col.active_border"] = light and "rgba(365e6bff)"
            or viaduct and "rgba(e8b782ff)" or "rgba(e7b86aff)",
        ["general.col.inactive_border"] = light and "rgba(8a867edd)"
            or viaduct and "rgba(405951ff)" or "rgba(41445e99)",
        ["decoration.rounding"] = viaduct and 10 or 14,
        ["decoration.shadow.enabled"] = true,
        ["decoration.shadow.range"] = viaduct and 12 or 10,
        ["decoration.shadow.render_power"] = 2,
    }
    local function snapshot()
        local result = {}
        for key in pairs(appearance) do
            local value = hl.get_config(key)
            assert(value ~= nil, "Missing appearance option " .. key)
            result[key] = value
        end
        return result
    end
    saved = {version = 1, before = snapshot()}
    rawset(_G, slot, saved)
    hl.config(appearance)
    saved.applied = snapshot()
end
