local action, command = ...
local handles = _G.after_hours_super_launcher

if action == "restore" then
    for _, handle in ipairs(handles or {}) do handle:remove() end
    _G.after_hours_super_launcher = nil
    return "ok"
end

assert(not handles, "After Hours already owns Super handlers")
handles = {}
_G.after_hours_super_launcher = handles
local function toggle_launcher()
    local workspace = hl.get_active_special_workspace() or hl.get_active_workspace()
    if workspace and workspace.fullscreen_mode == 2 then return end
    hl.dispatch(hl.dsp.exec_cmd(command))
end
for _, key in ipairs({ "Super_L", "Super_R" }) do
    table.insert(handles, assert(hl.bind(key, toggle_launcher, {
        release = true, description = "After Hours launcher",
    })))
end
return "ok"
