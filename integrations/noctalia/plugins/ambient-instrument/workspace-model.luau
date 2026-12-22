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
  if type(id) ~= "number" or id % 1 ~= 0 or id == 0 then
    local name = workspace and workspace.name
    if type(name) == "string" and name:match("^special:[%w_.%-]+$") then return name end
    return nil
  end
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
    local isSpecial = special == true or key:match("^special:") ~= nil
    local entry = byId[key]
    if not entry then
      entry = { id = workspace.id, key = key, name = workspace.name, monitor = monitor,
        special = isSpecial, fullscreen = workspace.hasfullscreen == true, windows = {} }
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
    if type(a.id) == "number" and type(b.id) == "number" then return a.id < b.id end
    if type(a.id) == "number" then return true end
    if type(b.id) == "number" then return false end
    return tostring(a.key) < tostring(b.key)
  end)
  return view
end

-- Overview layouts keep only workspaces with mapped clients and the active
-- workspace on each output. Historical empty workspaces remain in the full
-- snapshot for exact actions, but they do not consume the visual surface.
function model.activeWorkspaces(view)
  local result = {}
  for _, workspace in ipairs(view and view.workspaces or {}) do
    if not workspace.special and (workspace.active or #workspace.windows > 0) then
      table.insert(result, workspace)
    end
  end
  return result
end

local accents = {
  ["á"]="a", ["é"]="e", ["í"]="i", ["ó"]="o", ["ú"]="u", ["ü"]="u", ["ñ"]="n",
  ["Á"]="a", ["É"]="e", ["Í"]="i", ["Ó"]="o", ["Ú"]="u", ["Ü"]="u", ["Ñ"]="n",
}

function model.fold(text)
  return (text:gsub("[\194-\244][\128-\191]+", accents)):lower()
end

function model.matches(item, query)
  local w, ws = item.window, item.workspace
  local monitor = ws.monitor and ws.monitor.name or ""
  return model.fold(table.concat({w.title or "", w.class or "", w.initialClass or "",
    ws.key or "", ws.name or "", monitor}, " ")):find(model.fold(query), 1, true) ~= nil
end

function model.iconCandidates(window)
  local names, seen = {}, {}
  local function add(name)
    if name ~= "" and not seen[name] then
      seen[name] = true
      table.insert(names, name)
    end
  end
  for _, name in ipairs({window.class or "", window.initialClass or ""}) do
    if #name <= 180 and name:match("^[%w_%. %-]+$") then
      add(name)
      add(name:lower())
      add((name:lower():gsub(" +", "-")))
    end
  end
  return names
end

function model.switcherPage(index, count, capacity)
  local pages = math.max(1, math.ceil(count / capacity))
  local page = math.floor((math.max(1, math.min(index, count)) - 1) / capacity) + 1
  return page, pages, (page - 1) * capacity + 1, math.min(count, page * capacity)
end

-- Hyprland uses focusHistoryID 0 for the most recently focused client. Keep
-- the quick switcher deterministic if multiple clients share or omit a rank.
function model.recentWindows(view)
  local result = {}
  for _, workspace in ipairs(view and view.workspaces or {}) do
    for _, window in ipairs(workspace.windows) do
      table.insert(result, { window = window, workspace = workspace })
    end
  end
  table.sort(result, function(a, b)
    local aRank = tonumber(a.window.focusHistoryID) or math.huge
    local bRank = tonumber(b.window.focusHistoryID) or math.huge
    if aRank ~= bRank then return aRank < bRank end
    return tostring(a.window.address) < tostring(b.window.address)
  end)
  return result
end

function model.firstFreeWorkspaceId(view)
  local used, highest = {}, 0
  for _, workspace in ipairs(view and view.workspaces or {}) do
    local id = tonumber(workspace.id)
    if id and id > 0 and id % 1 == 0 then
      used[id] = true
      highest = math.max(highest, id)
    end
  end
  for id = 1, 10 do if not used[id] then return id end end
  return highest + 1
end

-- Quote bytes as decimal escapes so even class strings containing Lua syntax,
-- controls, or non-ASCII text remain data in a fixed compositor expression.
local function quote(value)
  return '"' .. (value:gsub(".", function(c) return string.format("\\%03d", string.byte(c)) end)) .. '"'
end

function model.action(verb, window, workspace)
  if verb == "new_workspace" then
    local monitor = workspace and workspace.monitor
    local id = tonumber(workspace and workspace.newId)
    if type(monitor and monitor.name) ~= "string" or monitor.name == ""
        or not id or id < 1 or id % 1 ~= 0 or id > 1000000 then return nil end
    return "hl.dispatch(hl.dsp.focus({monitor=" .. quote(monitor.name)
      .. "})); hl.dispatch(hl.dsp.focus({workspace=" .. tostring(id) .. "}))"
  end
  local dest
  if verb == "workspace" or verb == "move" then
    local key = model.workspaceKey(workspace)
    if not key or workspace.special then return nil end
    dest = "local ws=hl.get_workspace(" .. key .. "); assert(ws and ws.id==" .. key
      .. " and ws.name==" .. quote(workspace.name or key) .. ',"Workspace changed"); '
    local targetMonitorId = tonumber(workspace.monitor and workspace.monitor.id)
    if targetMonitorId and targetMonitorId >= 0 then
      dest = dest .. "assert(ws.monitor and ws.monitor.id==" .. tostring(targetMonitorId)
        .. ',"Output changed"); '
    end
    if verb == "workspace" then
      return dest .. "hl.dispatch(hl.dsp.focus({workspace=ws.id}))"
    end
  end
  if not model.token(window) then return nil end
  local selector = '"address:' .. window.address .. '"'
  local class = clientClass(window)
  if not class then return nil end
  local sourceWorkspaceId = model.workspaceKey(window.workspace)
  local workspaceGuard = ""
  if sourceWorkspaceId then
    if type(window.workspace.id) == "number" then
      workspaceGuard = " and w.workspace and w.workspace.id==" .. sourceWorkspaceId
    else
      workspaceGuard = " and w.workspace and w.workspace.name==" .. quote(sourceWorkspaceId)
    end
  end
  local identity = "local w=hl.get_window(" .. selector .. "); assert(w and w.mapped and w.pid=="
    .. tostring(window.pid) .. " and (w.initial_class==" .. quote(class) .. " or w.class==" .. quote(class) .. ")"
    .. workspaceGuard .. ',"Window changed"); '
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
    if type(window.workspace and window.workspace.name) == "string"
        and window.workspace.name:match("^special:") then return nil end
    return dest .. identity .. "hl.dispatch(hl.dsp.window.move({window=" .. selector .. ",workspace=ws.id,follow=false}))"
  end
  return nil
end

return model
