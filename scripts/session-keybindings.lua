-- Reversible bindings owned only by the active After Hours session.
local action, command = ...
local key = "SUPER + TAB"

local function restoreBase()
    local callback = _G.after_hours_super_tab_callback
    assert(type(callback) == "function", "The baseline Super+Tab callback is unavailable")
    if _G.after_hours_super_tab_handle then
        return
    end
    _G.after_hours_super_tab_handle = assert(hl.bind(key, callback))
end

if action == "restore" then
    local active = _G.after_hours_session_super_tab
    if active then
        active:remove()
        _G.after_hours_session_super_tab = nil
    end
    restoreBase()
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
