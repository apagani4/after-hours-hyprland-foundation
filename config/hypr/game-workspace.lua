-- Opt-in true-fullscreen game isolation for Hyprland 0.57 Lua configs.
-- Only exact classes supplied by the owner are eligible. No generic
-- fullscreen rule is installed, and a game is never minimized.
return function(policy)
    if type(policy) ~= "table" or policy.enabled ~= true then
        return false
    end

    if type(policy.classes) ~= "table" then
        return false
    end

    local allowed = {}
    for class, enabled in pairs(policy.classes) do
        if enabled == true and type(class) == "string" then
            allowed[string.lower(class)] = true
        end
    end

    local handled = {}
    local warned = {}

    local function notify(text)
        hl.notification.create({ text = text, timeout = 5000 })
    end

    local function destinationOn(monitor, origin)
        local selected = nil
        local workspaces = hl.get_workspaces()
        local occupied = {}
        for _, workspace in ipairs(workspaces) do
            if workspace.id then
                occupied[workspace.id] = true
            end
            if workspace.id and workspace.id > 0 and not workspace.special
                    and workspace.is_empty and workspace.monitor
                    and workspace.monitor.name == monitor.name
                    and workspace.id ~= origin.id
                    and (not selected or workspace.id < selected.id) then
                selected = workspace
            end
        end
        if selected then
            return selected, selected.id
        end
        -- Empty non-persistent workspaces may be removed immediately when
        -- left. Create the first globally unused numeric ID by moving the
        -- window; Hyprland creates it on the window's monitor. Verify below.
        for id = 1, 999 do
            if not occupied[id] then
                return id, id
            end
        end
        return nil, nil
    end

    local function consider(window)
        if not window or window.fullscreen ~= 2 or not window.address or not window.pid then
            return
        end
        local class = type(window.class) == "string" and string.lower(window.class) or ""
        if not allowed[class] then
            return
        end

        local current = hl.get_window("address:" .. window.address)
        if not current or current.pid ~= window.pid or not current.workspace
                or not current.monitor or current.workspace.special then
            return
        end
        local identity = current.address .. ":" .. tostring(current.pid)
        if handled[identity] then
            return
        end

        local origin = current.workspace
        local monitor = current.monitor
        local target, targetId = destinationOn(monitor, origin)
        if not target or not targetId then
            if not warned[identity] then
                warned[identity] = true
                notify("No empty workspace on " .. monitor.name .. "; the game stayed in place.")
            end
            return
        end

        handled[identity] = true
        hl.dispatch(hl.dsp.window.move({
            window = "address:" .. current.address,
            workspace = target,
            follow = false,
        }))

        local moved = hl.get_window("address:" .. current.address)
        if not moved or moved.pid ~= current.pid or not moved.workspace or not moved.monitor
                or moved.monitor.name ~= monitor.name then
            if moved and moved.pid == current.pid then
                hl.dispatch(hl.dsp.window.move({
                    window = "address:" .. current.address,
                    workspace = origin,
                    follow = false,
                }))
            end
            handled[identity] = nil
            notify("Game isolation was cancelled; the original monitor was kept.")
            return
        end

        if moved.fullscreen ~= 2 then
            hl.dispatch(hl.dsp.window.fullscreen({
                window = "address:" .. current.address,
                action = "set",
            }))
            moved = hl.get_window("address:" .. current.address)
        end

        if not moved or moved.pid ~= current.pid or moved.fullscreen ~= 2
                or not moved.workspace or moved.workspace.id ~= targetId then
            local latest = hl.get_window("address:" .. current.address)
            if latest and latest.pid == current.pid then
                hl.dispatch(hl.dsp.window.move({
                    window = "address:" .. current.address,
                    workspace = origin,
                    follow = false,
                }))
                if latest.fullscreen ~= 2 then
                    hl.dispatch(hl.dsp.window.fullscreen({
                        window = "address:" .. current.address,
                        action = "set",
                    }))
                end
            end
            handled[identity] = nil
            notify("Game isolation was cancelled; fullscreen stayed on its original workspace.")
            return
        end

        notify("Game moved to workspace " .. tostring(targetId) .. " on " .. monitor.name
            .. "; return with Super+" .. tostring(origin.id) .. ".")
    end

    hl.on("window.open", consider)
    hl.on("window.fullscreen", consider)
    return true
end
