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

local function suspendWindowSwitcherOwned()
    local active = _G.after_hours_session_window_switcher_handles
    if type(active) == "table" then
        for _, handle in ipairs(active) do
            if handle then handle:remove() end
        end
    end
    _G.after_hours_session_window_switcher_handles = nil
end

local function removeBaselineWindowSwitcher()
    for _, name in ipairs({ "after_hours_alt_tab_handle", "after_hours_alt_shift_tab_handle" }) do
        local handle = _G[name]
        if handle then
            handle:remove()
            _G[name] = nil
        end
    end
end

local function restoreBaselineWindowSwitcher()
    local nextCallback = _G.after_hours_alt_tab_callback
    local previousCallback = _G.after_hours_alt_shift_tab_callback
    if type(nextCallback) ~= "function" or type(previousCallback) ~= "function" then return false end
    if not _G.after_hours_alt_tab_handle then
        _G.after_hours_alt_tab_handle = assert(hl.bind("ALT + TAB", nextCallback, {
            description = "After Hours baseline Alt+Tab",
        }))
    end
    if not _G.after_hours_alt_shift_tab_handle then
        _G.after_hours_alt_shift_tab_handle = assert(hl.bind("ALT + SHIFT + TAB", previousCallback, {
            description = "After Hours baseline Alt+Shift+Tab",
        }))
    end
    return true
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

if action == "window-switcher-suspend" then
    -- A config reload re-registers the baseline binds before the Noctalia
    -- service sees configreloaded. Remove only the temporary session handles.
    suspendWindowSwitcherOwned()
    return "ok"
end

if action == "window-switcher-restore" then
    suspendWindowSwitcherOwned()
    removeBaselineWindowSwitcher()
    restoreBaselineWindowSwitcher()
    return "ok"
end

if action == "window-switcher-apply" then
    assert(type(command) == "string" and #command > 0 and #command <= 4096
        and not command:find("[%c]"), "Invalid native window switcher command")
    assert(type(_G.after_hours_alt_tab_callback) == "function"
        and type(_G.after_hours_alt_shift_tab_callback) == "function"
        and _G.after_hours_alt_tab_handle and _G.after_hours_alt_shift_tab_handle,
        "The portable Alt+Tab handles are unavailable")
    suspendWindowSwitcherOwned()
    removeBaselineWindowSwitcher()
    _G.after_hours_session_window_switcher_handles = {
        assert(hl.bind("ALT + TAB", hl.dsp.exec_cmd(command), {
            description = "After Hours native window switcher",
        })),
        assert(hl.bind("ALT + SHIFT + TAB", hl.dsp.exec_cmd(command .. " reverse"), {
            description = "After Hours native window switcher",
        })),
    }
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
