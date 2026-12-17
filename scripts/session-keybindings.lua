-- Reversible bindings owned only by the active After Hours session.
local action, command = ...
local key = "SUPER + TAB"

local function restoreBase()
    local callback = _G.after_hours_super_tab_callback
    -- Some users have a bind from their own config rather than this portable
    -- baseline. It has no recoverable Lua handle, so leave it alone.
    if type(callback) ~= "function" then return false end
    if _G.after_hours_super_tab_handle then
        return true
    end
    _G.after_hours_super_tab_handle = assert(hl.bind(key, callback, {
        description = "After Hours baseline overview",
    }))
    return true
end

local function suspendOwned()
    local active = _G.after_hours_session_super_tab
    if active then
        active:remove()
        _G.after_hours_session_super_tab = nil
    end
    local base = _G.after_hours_super_tab_handle
    if base then
        base:remove()
        _G.after_hours_super_tab_handle = nil
    end
end

if action == "restore" then
    suspendOwned()
    restoreBase()
    return "ok"
end

if action == "suspend" then
    suspendOwned()
    return "ok"
end

assert(action == "apply" and type(command) == "string" and #command > 0 and #command <= 4096
    and not command:find("[%c]"), "Invalid session binding request")
local active = _G.after_hours_session_super_tab
if active then
    active:remove()
    _G.after_hours_session_super_tab = nil
end
local base = _G.after_hours_super_tab_handle
if base then
    base:remove()
    _G.after_hours_super_tab_handle = nil
end
_G.after_hours_session_super_tab = assert(hl.bind(key, hl.dsp.exec_cmd(command), {
    description = "After Hours overview",
}))
return "ok"
