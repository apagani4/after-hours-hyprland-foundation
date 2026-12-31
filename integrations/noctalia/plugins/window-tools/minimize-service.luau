-- After Hours recoverable minimization.
--
-- Hyprland has no general minimize dispatcher. This service uses a private
-- special workspace and keeps only bounded, validated origin metadata. It is
-- intentionally independent from the community minimize plugin.

local MINIMIZED_WORKSPACE = "special:after-hours-minimized"
local MAX_TITLE = 180
local MAX_CLASS = 120
local SAFETY_REFRESH_MS = 8000
local IDLE_SAFETY_REFRESH_MS = 30000
local state = { windows = {}, order = {}, origins = {}, busy = false, pending = nil,
  lastRefresh = 0, generation = 0, subscription = nil }

local function validAddress(value)
  return type(value) == "string" and #value <= 20 and value:match("^0x[%da-fA-F]+$") ~= nil
end

local function validId(value)
  return type(value) == "number" and value == value and value >= 1 and value <= 2147483647
    and value % 1 == 0
end

local function clean(value, limit)
  if type(value) ~= "string" then return "" end
  value = value:gsub("%c", " "):gsub("[/\\]", "")
  if #value > limit then value = value:sub(1, limit) end
  return value
end

local function decode(text)
  if type(text) ~= "string" or text == "" then return nil end
  local value = noctalia.json.decode(text)
  return type(value) == "table" and value or nil
end

local function run(args, callback)
  return noctalia.runAsync(args, callback, 4000)
end

local function standaloneSuperBinding(bind)
  if type(bind) ~= "table" or (bind.submap or "") ~= "" then return false end
  local key = string.lower(tostring(bind.key or ""))
  return key == "super_l" or key == "super_r" or bind.keycode == 133 or bind.keycode == 134
end

local function reapplySuperAfterReload()
  if noctalia.getenv("AFTER_HOURS_SUPER_LAUNCHER") ~= "1"
      or (noctalia.getenv("AFTER_HOURS_NOCTALIA_MODE") == "gaming"
        and noctalia.getenv("AFTER_HOURS_SUPER_IN_GAMING") ~= "1") then return end
  local sourcePath = noctalia.getenv("AFTER_HOURS_SUPER_SOURCE")
  local command = noctalia.getenv("AFTER_HOURS_SUPER_COMMAND")
  if type(sourcePath) ~= "string" or type(command) ~= "string"
      or sourcePath == "" or command == "" or #command > 4096
      or command:find("[%c]" ) then
    noctalia.log("window-tools: Super reactivation has no verified command")
    return
  end
  local source = noctalia.readFile(sourcePath)
  if type(source) ~= "string" or source == "" or #source > 16000 then
    noctalia.log("window-tools: Super reactivation source is unavailable")
    return
  end
  run({ "hyprctl", "-j", "binds" }, function(result)
    if result.exitCode ~= 0 then return end
    local binds = decode(result.stdout)
    if type(binds) ~= "table" then return end
    for _, bind in ipairs(binds) do
      if standaloneSuperBinding(bind) then
        if bind.description ~= "After Hours launcher" then
          noctalia.log("window-tools: keeping an existing standalone Super binding")
        end
        return
      end
    end
    local expression = "(function(...) " .. source .. "\nend)(\"apply\","
      .. (noctalia.json.encode(command) or "\"\"") .. ")"
    run({ "hyprctl", "eval", expression }, function(applied)
      if applied.exitCode ~= 0 then
        noctalia.log("window-tools: Super reactivation failed")
      end
    end)
  end)
end

local function reapplyOverviewBinding()
  local sourcePath = noctalia.getenv("AFTER_HOURS_OVERVIEW_SOURCE")
  local command = noctalia.getenv("AFTER_HOURS_OVERVIEW_COMMAND")
  if type(sourcePath) ~= "string" or type(command) ~= "string"
      or sourcePath == "" or command == "" or #command > 4096
      or command:find("[%c]") then return end
  local source = noctalia.readFile(sourcePath)
  if type(source) ~= "string" or source == "" or #source > 16000 then
    noctalia.log("window-tools: Super+Tab reactivation source is unavailable")
    return
  end
  run({ "hyprctl", "-j", "binds" }, function(result)
    if result.exitCode ~= 0 then return end
    local binds = decode(result.stdout)
    if type(binds) ~= "table" then return end
    local external = 0
    for _, bind in ipairs(binds) do
      if bind.modmask == 64 and string.upper(tostring(bind.key or "")) == "TAB"
          and (bind.submap or "") == ""
          and bind.description ~= "After Hours baseline overview"
          and bind.description ~= "After Hours overview" then
        external += 1
      end
    end
    if external > 0 then
      local expression = "(function(...) " .. source .. "\nend)(\"suspend\")"
      run({ "hyprctl", "eval", expression }, function(suspended)
        if suspended.exitCode ~= 0 then
          noctalia.log("window-tools: could not suspend owned Super+Tab bind with an external conflict")
          return
        end
        noctalia.log("window-tools: Super+Tab has " .. tostring(external)
          .. " external bind(s); kept them intact and suspended the After Hours bind. "
          .. "Remove or comment the duplicate source bind, or use one updated bridge.")
      end)
      return
    end
    -- Reconcile after configreloaded: the base callback may have been
    -- re-registered by the user's Lua config.
    local expression = "(function(...) " .. source .. "\nend)(\"apply\","
      .. (noctalia.json.encode(command) or "\"\"") .. ")"
    run({ "hyprctl", "eval", expression }, function(applied)
      if applied.exitCode ~= 0 then
        noctalia.log("window-tools: Super+Tab reactivation failed")
        return
      end
      run({ "hyprctl", "-j", "binds" }, function(verified)
        if verified.exitCode ~= 0 then return end
        local current = decode(verified.stdout)
        local count = 0
        for _, bind in ipairs(type(current) == "table" and current or {}) do
          if bind.modmask == 64 and string.upper(tostring(bind.key or "")) == "TAB"
              and (bind.submap or "") == "" then count += 1 end
        end
        if count ~= 1 then
          noctalia.log("window-tools: Super+Tab still has an unowned conflicting bind; "
            .. "kept it intact rather than deleting a personal callback")
        end
      end)
    end)
  end)
end

local function reapplyWindowSwitcherBinding()
  if noctalia.getenv("AFTER_HOURS_NATIVE_WINDOW_SWITCHER") ~= "1" then return end
  local sourcePath = noctalia.getenv("AFTER_HOURS_WINDOW_SWITCHER_SOURCE")
  local command = noctalia.getenv("AFTER_HOURS_WINDOW_SWITCHER_COMMAND")
  if type(sourcePath) ~= "string" or type(command) ~= "string"
      or sourcePath == "" or command == "" or #command > 4096
      or command:find("[%c]") then
    noctalia.log("window-tools: native WindowSwitcher reactivation has no verified command")
    return
  end
  local source = noctalia.readFile(sourcePath)
  if type(source) ~= "string" or source == "" or #source > 16000 then
    noctalia.log("window-tools: native WindowSwitcher reactivation source is unavailable")
    return
  end
  run({ "hyprctl", "-j", "binds" }, function(result)
    if result.exitCode ~= 0 then return end
    local binds = decode(result.stdout)
    if type(binds) ~= "table" then return end
    local baselineNext, baselineReverse, external = 0, 0, 0
    for _, bind in ipairs(binds) do
      if (bind.modmask == 8 or bind.modmask == 9)
          and string.upper(tostring(bind.key or "")) == "TAB"
          and (bind.submap or "") == "" then
        if bind.modmask == 8 and bind.description == "After Hours baseline Alt+Tab" then
          baselineNext += 1
        elseif bind.modmask == 9 and bind.description == "After Hours baseline Alt+Shift+Tab" then
          baselineReverse += 1
        elseif bind.description ~= "After Hours native window switcher" then
          external += 1
        end
      end
    end
    local action = "window-switcher-apply"
    if baselineNext ~= 1 or baselineReverse ~= 1 or external > 0 then
      action = "window-switcher-suspend"
      noctalia.log("window-tools: Alt+Tab has an external or ambiguous binding; kept it intact and suspended the native WindowSwitcher binding")
    end
    local expression = "(function(...) " .. source .. "\nend)(" .. noctalia.json.encode(action) .. ","
      .. (noctalia.json.encode(command) or "\"\"") .. ")"
    run({ "hyprctl", "eval", expression }, function(applied)
      if applied.exitCode ~= 0 then
        noctalia.log("window-tools: native WindowSwitcher reactivation failed")
        return
      end
      if action ~= "window-switcher-apply" then return end
      run({ "hyprctl", "-j", "binds" }, function(verified)
        if verified.exitCode ~= 0 then return end
        local current = decode(verified.stdout)
        local nativeCount, cycleCount = 0, 0
        for _, bind in ipairs(type(current) == "table" and current or {}) do
          if (bind.modmask == 8 or bind.modmask == 9)
              and string.upper(tostring(bind.key or "")) == "TAB"
              and (bind.submap or "") == "" then
            if bind.description == "After Hours native window switcher" then nativeCount += 1 end
            if bind.dispatcher == "HL.Dispatcher(cycle_next)" then cycleCount += 1 end
          end
        end
        if nativeCount ~= 2 or cycleCount ~= 0 then
          noctalia.log("window-tools: native WindowSwitcher did not replace both Alt+Tab cycle binds cleanly")
        end
      end)
    end)
  end)
end

local function ipc(action, payload)
  local args = { "noctalia", "msg", "plugin", "after-hours/window-tools:minimize", "all", action }
  if payload ~= nil then table.insert(args, payload) end
  return run(args, function(result)
    if result.exitCode ~= 0 then noctalia.log("window-tools action failed: " .. action) end
  end)
end

local dataDir = noctalia.pluginDataDir()
local originsFile = dataDir and dataDir .. "/origins.json" or nil

local function loadOrigins()
  if not originsFile or not noctalia.fileExists(originsFile) then return end
  local value = decode(noctalia.readFile(originsFile))
  if type(value) ~= "table" then return end
  for address, origin in pairs(value) do
    if validAddress(address) and type(origin) == "table" and validId(origin.workspaceId) then
      state.origins[address] = {
        workspaceId = origin.workspaceId,
        workspaceName = clean(origin.workspaceName, 100),
        monitor = clean(origin.monitor, 80),
        pid = validId(origin.pid) and origin.pid or nil,
        floating = origin.floating == true,
      }
    end
  end
end

local function saveOrigins()
  if originsFile then noctalia.writeFile(originsFile, noctalia.json.encode(state.origins) or "{}") end
end

local function entry(client, origin)
  local class = clean(client.class ~= "" and client.class or client.initialClass, MAX_CLASS)
  return {
    address = client.address,
    pid = client.pid,
    class = class,
    title = clean(client.title, MAX_TITLE),
    workspaceName = MINIMIZED_WORKSPACE,
    originWorkspace = origin and clean(origin.workspaceName, 100) or "",
    originMonitor = origin and clean(origin.monitor, 80) or "",
  }
end

local function publish()
  local encoded = noctalia.json.encode(state.windows) or "[]"
  if encoded ~= state.published then
    state.published = encoded
    noctalia.state.set("windows", encoded)
  end
end

local function refresh()
  if state.busy then state.pending = true; return end
  state.busy = true
  local generation = state.generation
  if not run({ "hyprctl", "-j", "clients" }, function(result)
    if generation ~= state.generation then return end
    state.busy = false
    if result.exitCode == 0 then
      local clients = decode(result.stdout)
      if clients then
        local present, byAddress = {}, {}
        for _, client in ipairs(clients) do
          if validAddress(client.address) and client.mapped ~= false then
            byAddress[client.address] = client
            if client.workspace and client.workspace.name == MINIMIZED_WORKSPACE then
              present[client.address] = client
            end
          end
        end
        local nextWindows, nextOrder = {}, {}
        for _, address in ipairs(state.order) do
          if present[address] then
            table.insert(nextWindows, entry(present[address], state.origins[address]))
            table.insert(nextOrder, address)
          end
        end
        for address, client in pairs(present) do
          if not table.find(nextOrder, address) then
            table.insert(nextWindows, entry(client, state.origins[address]))
            table.insert(nextOrder, address)
          end
        end
        local pruned = false
        for address in pairs(state.origins) do
          if not byAddress[address] then
            state.origins[address] = nil
            pruned = true
          end
        end
        if pruned then saveOrigins() end
        state.windows, state.order = nextWindows, nextOrder
        state.lastRefresh = noctalia.nowMs()
        publish()
      end
    end
    if state.pending then state.pending = nil; refresh() end
  end) then
    state.busy = false
  end
end

local function findClient(address, callback)
  if not validAddress(address) then return end
  local generation = state.generation
  run({ "hyprctl", "-j", "clients" }, function(result)
    if generation ~= state.generation or result.exitCode ~= 0 then return end
    local clients = decode(result.stdout)
    if not clients then return end
    for _, client in ipairs(clients) do
      if client.address == address then callback(client); return end
    end
  end)
end

local function activeClient(callback)
  run({ "hyprctl", "-j", "activewindow" }, function(result)
    if result.exitCode ~= 0 then return end
    local client = decode(result.stdout)
    if type(client) ~= "table" or not validAddress(client.address)
        or not validId(client.pid) or client.mapped == false
        or client.acceptsInput == false then return end
    callback(client)
  end)
end

local function parseDecoratedIdentity(payload)
  if type(payload) ~= "string" then return nil end
  local address, pidText, maximizedText = payload:match("^identity%s+(0x[%da-fA-F]+)%s+(%d+)%s+([01])$")
  if validAddress(address) and validId(tonumber(pidText)) then
    return address, tonumber(pidText), maximizedText == "1"
  end
  local address, pidText = payload:match("^identity%s+(0x[%da-fA-F]+)%s+(%d+)$")
  local pid = tonumber(pidText)
  if not validAddress(address) or not validId(pid) then return nil end
  return address, pid
end

local function remember(address, client)
  local workspace = client.workspace or {}
  if not validId(workspace.id) or type(workspace.name) ~= "string" or workspace.name:match("^special:") then
    return false
  end
  state.origins[address] = {
    workspaceId = workspace.id,
    workspaceName = clean(workspace.name, 100),
    monitor = clean(client.monitorName, 80),
    pid = validId(client.pid) and client.pid or nil,
    floating = client.floating == true,
  }
  saveOrigins()
  return true
end

local function expression(address, action, workspaceId, pid)
  local selector = '"address:' .. address .. '"'
  local identity = 'local w=hl.get_window(' .. selector .. '); assert(w and w.mapped and w.pid==' .. tostring(pid)
    .. ',"Window changed"); '
  if action == "minimize" then
    return identity .. 'assert(w.workspace and not w.workspace.name:match("^special:"),"Window is already hidden"); '
      .. 'hl.dispatch(hl.dsp.window.move({window=' .. selector .. ',workspace="' .. MINIMIZED_WORKSPACE .. '",follow=false}))'
  end
  return identity .. 'assert(w.workspace and w.workspace.name=="' .. MINIMIZED_WORKSPACE .. '","Window is not minimized"); '
    .. 'hl.dispatch(hl.dsp.window.move({window=' .. selector .. ',workspace=' .. tostring(workspaceId) .. ',follow=false})); '
    .. 'hl.dispatch(hl.dsp.focus({window=' .. selector .. '}))'
end

local function dispatch(address, action, workspaceId, pid, done)
  local code = expression(address, action, workspaceId, pid)
  run({ "hyprctl", "eval", code }, function(result)
    if done then done(result.exitCode == 0) end
  end)
end

local function handleNativeMinimize(data)
  local address, value = tostring(data or ""):match("^(0x[%da-fA-F]+),([01])$")
  if not validAddress(address) or value ~= "1" then return end
  findClient(address, function(client)
    if not validAddress(client.address) or not validId(client.pid) or client.mapped == false
        or (client.workspace and client.workspace.name == MINIMIZED_WORKSPACE) then return end
    if not remember(address, client) then return end
    dispatch(address, "minimize", nil, client.pid, function(ok)
      if ok then refresh()
      else noctalia.log("window-tools: native minimize request could not be moved to the minimized shelf") end
    end)
  end)
end

local function windowActionExpression(client, action, desiredMaximized)
  local selector = '"address:' .. client.address .. '"'
  local identity = 'local w=hl.get_window(' .. selector .. '); assert(w and w.mapped and w.pid=='
    .. tostring(client.pid) .. ',"Window changed"); '
  if action == "close" then
    return identity .. 'hl.dispatch(hl.dsp.window.close({window=' .. selector .. '}))'
  end
  if action == "maximize" then
    local stateValue = client.fullscreen
    if stateValue ~= 0 and stateValue ~= 1 then return nil end
    local operation
    -- Hyprbars passes the state at press time: restore when already maximized,
    -- maximize when normal. This stays idempotent if focus clears that state.
    if desiredMaximized == true then operation = "unset"
    elseif desiredMaximized == false then operation = "set"
    else operation = stateValue == 1 and "unset" or "set" end
    return identity .. 'hl.dispatch(hl.dsp.window.fullscreen({window=' .. selector
      .. ',mode="maximized",action="' .. operation .. '",layout_aware=false}))'
  end
  return nil
end

local function windowAction(action, address, expectedPid, desiredMaximized)
  local function runFor(client)
    if not client or (address and client.address ~= address)
        or (expectedPid and client.pid ~= expectedPid) or client.mapped == false
        or client.acceptsInput == false then return end
    local code = windowActionExpression(client, action, desiredMaximized)
    if not code then return end
    run({ "hyprctl", "eval", code }, function(result)
      if result.exitCode ~= 0 then
        noctalia.log("window-tools: action failed: " .. action)
      end
    end)
  end
  if address then findClient(address, runFor)
  else activeClient(runFor) end
end

local function activeWorkspace(callback)
  run({ "hyprctl", "-j", "activeworkspace" }, function(result)
    local value = result.exitCode == 0 and decode(result.stdout) or nil
    callback(value and validId(value.id) and value.id or nil)
  end)
end

local function minimize(address, expectedPid)
  local function target(client)
    if not client or not validAddress(client.address) or client.mapped == false
        or client.acceptsInput == false or (expectedPid and client.pid ~= expectedPid) then return end
    if not remember(client.address, client) then return end
    local origin = state.origins[client.address]
    dispatch(client.address, "minimize", origin.workspaceId, client.pid, function(ok)
      if not ok then state.origins[client.address] = nil; saveOrigins() end
      refresh()
    end)
  end
  if validAddress(address) then findClient(address, target); return end
  run({ "hyprctl", "-j", "activewindow" }, function(result)
    if result.exitCode == 0 then target(decode(result.stdout)) end
  end)
end

local function isMinimized(address)
  for _, window in ipairs(state.windows) do if window.address == address then return window end end
  return nil
end

local function restore(address, expectedPid)
  local known = isMinimized(address)
  if not known or (expectedPid and known.pid ~= expectedPid) then return end
  local origin = state.origins[address]
  local function withDestination(destination)
    if not validId(destination) then return end
    findClient(address, function(client)
      if not client or client.mapped == false or not client.workspace
          or client.workspace.name ~= MINIMIZED_WORKSPACE
          or (expectedPid and client.pid ~= expectedPid) then refresh(); return end
      local pid = client.pid
      dispatch(address, "restore", destination, pid, function(ok)
        if ok then state.origins[address] = nil; saveOrigins() end
        refresh()
      end)
    end)
  end
  if noctalia.getConfig("restore_to") == "origin" and origin and validId(origin.workspaceId) then
    run({ "hyprctl", "-j", "workspaces" }, function(result)
      local workspaces = result.exitCode == 0 and decode(result.stdout) or {}
      for _, workspace in ipairs(workspaces) do
        if workspace.id == origin.workspaceId then withDestination(origin.workspaceId); return end
      end
      activeWorkspace(withDestination)
    end)
  else
    activeWorkspace(withDestination)
  end
end

local function restoreAll()
  local addresses = {}
  for _, window in ipairs(state.windows) do table.insert(addresses, window.address) end
  for _, address in ipairs(addresses) do restore(address) end
end

local function handle(action, payload)
  local address, pid, desiredMaximized = parseDecoratedIdentity(payload)
  if type(payload) == "string" and payload:match("^identity") and not address then
    noctalia.log("window-tools: rejected malformed decorated-window identity")
    return
  end
  if action == "minimize" then
    if not address and validAddress(payload) then address = payload end
    minimize(address, pid)
  elseif action == "maximize" or action == "close" then windowAction(action, address, pid, desiredMaximized)
  elseif action == "restore" then restore(address or payload, pid)
  elseif action == "restore-last" then restore(state.order[1])
  elseif action == "restore-all" then restoreAll()
  elseif action == "panel" then noctalia.togglePanel("after-hours/window-tools:minimized_panel") end
end

function onIpc(action, payload) handle(action, payload) end

local relevant = { openwindow = true, closewindow = true, movewindowv2 = true, activewindowv2 = true,
  workspacev2 = true, monitorremoved = true, monitoraddedv2 = true, monitorlayout = true,
  configreloaded = true, minimized = true }
state.subscription = noctalia.compositor.subscribe({}, function(event, data)
  if event == "reset" then refresh(); return end
  if event == "minimized" then
    handleNativeMinimize(data)
  elseif event == "activewindowv2" and noctalia.getConfig("restore_on_focus") ~= false
      and validAddress("0x" .. tostring(data or "")) and isMinimized("0x" .. tostring(data)) then
    restore("0x" .. tostring(data))
  elseif event == "configreloaded" then
    refresh()
    reapplySuperAfterReload()
    reapplyOverviewBinding()
    reapplyWindowSwitcherBinding()
  elseif relevant[event] then
    refresh()
  end
end)

loadOrigins()
refresh()
noctalia.setUpdateInterval(1500)

function update()
  local now = noctalia.nowMs()
  -- Keep the short safety interval when there is state to recover or no event stream.
  local idle = state.subscription ~= nil and #state.windows == 0 and next(state.origins) == nil
  local interval = idle and IDLE_SAFETY_REFRESH_MS or SAFETY_REFRESH_MS
  if now - state.lastRefresh >= interval then refresh() end
end

function onOutputsChanged() refresh() end
function onConfigChanged() refresh() end
function onExit()
  state.generation = state.generation + 1
  if state.subscription then noctalia.compositor.unsubscribe(state.subscription) end
end
