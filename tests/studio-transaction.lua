-- Exercise the plugin through its actual render callbacks with a native IPC
-- double. The mock rejects a command after one successful write.
local settings = {
  ["theme.mode"] = "light",
  ["theme.source"] = "custom",
  ["theme.custom_palette"] = "Paper",
  ["dock.pinned"] = "favorite fixture",
  ["desktop_widgets.widget.fixture.cx"] = 120,
}
local appliedWallpaper = "/fixture/paper-left.svg"
local rejectedAction
local controls
local calls = {}
local files = {}

ui = setmetatable({}, {
  __index = function()
    return function(props, children) return { props = props, children = children or {} } end
  end,
})
panel = {
  render = function(root)
    controls = {}
    local function collect(node)
      if node.props.text and node.props.onClick then controls[node.props.text] = node.props end
      if node.props.key and node.props.onChange then controls[node.props.key] = node.props end
      for _, child in ipairs(node.children) do collect(child) end
    end
    collect(root)
  end,
  close = function() end,
}
noctalia = {
  tr = function(key) return key:gsub("^studio%.", "") end,
  getConfig = function() return "/fixture" end,
  getSetting = function(key) return settings[key] end,
  outputs = function() return { { name = "TEST", x = 0 } } end,
  wallpaperPath = function() return appliedWallpaper end,
  expandPath = function(path) return path end,
  fileExists = function() return true end,
  pluginDataDir = function() return "/state" end,
  readFile = function(path) return files[path] end,
  writeFile = function(path, record) files[path] = record; return true end,
  json = { encode = function(record) return record end, decode = function(record) return record end },
  notify = function() end,
  notifyError = function() end,
  runAsync = function(argv, done)
    if argv[1] == "mv" then
      files[argv[5]] = files[argv[4]]
      files[argv[4]] = nil
      done({exitCode = 0})
      return true
    end
    local action = argv[3]
    calls[#calls + 1] = action
    if action == rejectedAction then
      rejectedAction = nil
      done({ exitCode = 1, stderr = "error: injected rejection" })
      return true
    end
    if action == "theme-mode-set" then
      settings["theme.mode"] = argv[4]
    elseif action == "color-scheme-set" then
      settings["theme.source"], settings["theme.custom_palette"] = argv[4], argv[5]
    elseif action == "wallpaper-set" then
      appliedWallpaper = argv[5]
    else
      error("unexpected write: " .. action)
    end
    onConfigChanged()
    done({ exitCode = 0, stdout = "ok" })
    return true
  end,
}

dofile(assert(arg[1], "pass the STUDIO plugin path"))
onOpen()
local function click(name)
  local control = assert(controls[name], name)
  assert(control.enabled ~= false, name .. " is disabled")
  local action = control.onClick
  if type(action) == "string" then action = _G[action] end
  action()
end

controls["studio-palette"].onChange(1)
assert(#calls == 0)
click("discard")
assert(#calls == 0 and not controls["apply"].enabled)
controls["studio-palette"].onChange(1)
rejectedAction = "color-scheme-set"
click("apply")
assert(table.concat(calls, ",") == "theme-mode-set,color-scheme-set,theme-mode-set")
assert(settings["theme.mode"] == "light" and settings["theme.custom_palette"] == "Paper")
assert(controls["studio-palette"].selectedIndex == 1 and controls.apply.enabled)
calls = {}
click("apply")
assert(settings["theme.mode"] == "dark" and settings["theme.custom_palette"] == "Viaduct")
assert(appliedWallpaper == "/fixture/paper-left.svg")
assert(settings["dock.pinned"] == "favorite fixture" and settings["desktop_widgets.widget.fixture.cx"] == 120)
appliedWallpaper = "/fixture/personal-new.png"
onOpen()
click("undo_last")
assert(settings["theme.mode"] == "light" and settings["theme.custom_palette"] == "Paper")
assert(appliedWallpaper == "/fixture/personal-new.png")

controls["studio-palette"].onChange(1)
click("apply")
settings["theme.custom_palette"] = "Tidal"
onConfigChanged()
calls = {}
click("undo_last")
assert(#calls == 0 and settings["theme.custom_palette"] == "Tidal")

-- Restart after step one, preserving an unrelated edit made afterwards.
settings["theme.mode"] = "dark"
files["/state/studio-transaction.json"] = {
  version = 1, phase = "applying", count = 2,
  steps = {
    {kind = "mode", key = "theme.mode", before = "light", after = "dark"},
    {kind = "palette", key = "theme.custom_palette", before = "Paper", after = "Viaduct"},
  },
}
onOpen()
assert(not controls["apply"].enabled)
click("try_recovery")
assert(settings["theme.mode"] == "light" and settings["theme.custom_palette"] == "Tidal")
click("keep_current")
assert(files["/state/studio-transaction.json"].count == 0)
print("Studio scope, partial failure, discard, persisted undo and interrupted recovery passed")
