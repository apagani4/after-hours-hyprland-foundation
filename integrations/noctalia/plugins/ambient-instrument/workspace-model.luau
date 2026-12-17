-- Projection from Hyprland's physical mode and logical client rectangles.
local model = {}

function model.monitorBounds(monitor)
  local scale = tonumber(monitor and monitor.scale)
  local w = tonumber(monitor and monitor.width)
  local h = tonumber(monitor and monitor.height)
  local x = tonumber(monitor and monitor.x)
  local y = tonumber(monitor and monitor.y)
  if not (scale and scale > 0 and w and w > 0 and h and h > 0 and x and y) then return nil end
  if (tonumber(monitor.transform) or 0) % 2 == 1 then w, h = h, w end
  return { x = x, y = y, w = w / scale, h = h / scale }
end

function model.project(client, display, width, height)
  if not display or client.hidden or not client.at or not client.size then return nil end
  local x, y = tonumber(client.at[1]), tonumber(client.at[2])
  local w, h = tonumber(client.size[1]), tonumber(client.size[2])
  if not (x and y and w and w > 0 and h and h > 0) then return nil end
  local left = math.max(0, x - display.x)
  local top = math.max(0, y - display.y)
  local right = math.min(display.w, x - display.x + w)
  local bottom = math.min(display.h, y - display.y + h)
  if left >= right or top >= bottom then return nil end
  return { x = left * width / display.w, y = top * height / display.h,
    w = (right - left) * width / display.w, h = (bottom - top) * height / display.h }
end

function model.token(client)
  local class = client and client.initialClass
  if type(class) ~= "string" or class == "" then class = client and client.class end
  if not client or type(client.address) ~= "string" or not client.address:match("^0x[%da-fA-F]+$")
      or type(client.pid) ~= "number" or client.pid < 1 or client.pid % 1 ~= 0
      or not client.mapped or type(class) ~= "string" or class == "" then return nil end
  return client.address .. ":" .. tostring(client.pid) .. ":" .. class
end

local function clientClass(client)
  local class = client and client.initialClass
  if type(class) ~= "string" or class == "" then class = client and client.class end
  return type(class) == "string" and class ~= "" and class or nil
end

function model.workspaceKey(workspace)
  local id = workspace and workspace.id
  if type(id) ~= "number" or id % 1 ~= 0 or id == 0 then return nil end
  return tostring(id)
end

function model.snapshot(monitors, workspaces, clients, active, origins)
  local view = { monitors = {}, workspaces = {}, minimized = {}, focused = active and active.address }
  origins = type(origins) == "table" and origins or {}
  local byId = {}
  for _, monitor in ipairs(monitors) do
    if not monitor.disabled and (not monitor.mirrorOf or monitor.mirrorOf == "none") then
      view.monitors[monitor.name] = monitor
      if monitor.focused then view.host = monitor end
    end
  end
  local function add(workspace, monitor, special)
    local key = model.workspaceKey(workspace)
    if not key then return end
    local entry = byId[key]
    if not entry then
      entry = { id = workspace.id, key = key, name = workspace.name, monitor = monitor,
        special = special, fullscreen = workspace.hasfullscreen == true, windows = {} }
      byId[key] = entry
      table.insert(view.workspaces, entry)
    end
    return entry
  end
  for _, workspace in ipairs(workspaces) do
    if workspace.name ~= "special:after-hours-minimized" then
      add(workspace, view.monitors[workspace.monitor], workspace.type == "special")
    end
  end
  for _, monitor in pairs(view.monitors) do
    local normal = add(monitor.activeWorkspace, monitor, false)
    local special = monitor.specialWorkspace
      and monitor.specialWorkspace.name ~= "special:after-hours-minimized"
      and add(monitor.specialWorkspace, monitor, true) or nil
    if normal then normal.active = true end
    if special then special.active = true end
    if monitor.focused then view.current = (special or normal or {}).key end
  end
  for _, window in ipairs(clients) do
    if model.token(window) then
      if window.workspace and window.workspace.name == "special:after-hours-minimized" then
        local origin = origins[window.address]
        local item = {}
        for key, value in pairs(window) do item[key] = value end
        if type(origin) == "table" and tonumber(origin.pid) == window.pid then
          item.originWorkspace = type(origin.workspaceName) == "string" and origin.workspaceName or ""
          item.originMonitor = type(origin.monitor) == "string" and origin.monitor or ""
        else
          item.originWorkspace = ""
          item.originMonitor = ""
        end
        table.insert(view.minimized, item)
      else
        local item = byId[model.workspaceKey(window.workspace)]
        if item then table.insert(item.windows, window) end
      end
    end
  end
  table.sort(view.workspaces, function(a, b)
    if a.monitor ~= b.monitor then
      if not a.monitor then return false end
      if not b.monitor then return true end
      if a.monitor.x ~= b.monitor.x then return a.monitor.x < b.monitor.x end
      if a.monitor.y ~= b.monitor.y then return a.monitor.y < b.monitor.y end
      return a.monitor.name < b.monitor.name
    end
    return a.id < b.id
  end)
  return view
end

-- Quote bytes as decimal escapes so even class strings containing Lua syntax,
-- controls, or non-ASCII text remain data in a fixed compositor expression.
local function quote(value)
  return '"' .. (value:gsub(".", function(c) return string.format("\\%03d", string.byte(c)) end)) .. '"'
end

function model.action(verb, window, workspace)
  local dest
  if verb == "workspace" or verb == "move" then
    local key = model.workspaceKey(workspace)
    if not key or workspace.special then return nil end
    dest = "local ws=hl.get_workspace(" .. key .. "); assert(ws and ws.id==" .. key
      .. " and ws.name==" .. quote(workspace.name or key) .. ',"Workspace changed"); '
    if verb == "workspace" then
      return dest .. "hl.dispatch(hl.dsp.focus({workspace=ws.id}))"
    end
  end
  if not model.token(window) then return nil end
  local selector = '"address:' .. window.address .. '"'
  local class = clientClass(window)
  if not class then return nil end
  local identity = "local w=hl.get_window(" .. selector .. "); assert(w and w.mapped and w.pid=="
    .. tostring(window.pid) .. " and (w.initial_class==" .. quote(class) .. " or w.class==" .. quote(class) .. ")"
    .. ',"Window changed"); '
  if verb == "focus" then return identity .. "hl.dispatch(hl.dsp.focus({window=" .. selector .. "}))" end
  if verb == "close" then return identity .. "hl.dispatch(hl.dsp.window.close({window=" .. selector .. "}))" end
  if verb == "maximize" or verb == "restore" then
    local expected = verb == "restore" and 1 or 0
    if window.fullscreen ~= expected then return nil end
    return identity .. "assert(w.fullscreen==" .. expected .. ', "Window state changed"); '
      .. "hl.dispatch(hl.dsp.window.fullscreen({window=" .. selector .. ',mode="maximized",action="'
      .. (expected == 0 and "set" or "unset") .. '",layout_aware=false}))'
  end
  if verb == "move" then
    return dest .. identity .. "hl.dispatch(hl.dsp.window.move({window=" .. selector .. ",workspace=ws.id,follow=false}))"
  end
  return nil
end

return model
