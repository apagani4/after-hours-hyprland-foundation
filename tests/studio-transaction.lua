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
      for _, child in ipairs(node.children) do collect(child) end
    end
    collect(root)
  end,
  close = function() end,
}
noctalia = {
  getConfig = function() return "/fixture" end,
  getSetting = function(key) return settings[key] end,
  outputs = function() return { { name = "TEST", x = 0 } } end,
  wallpaperPath = function() return appliedWallpaper end,
  expandPath = function(path) return path end,
  fileExists = function() return true end,
  notify = function() end,
  notifyError = function() end,
  runAsync = function(argv, done)
    local action = argv[3]
    calls[#calls + 1] = action
    if action == rejectedAction then
      rejectedAction = nil
      done({ exitCode = 1, stderr = "error: injected rejection" })
      return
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
  end,
}

dofile(assert(arg[1], "pass the STUDIO plugin path"))
onOpen()
local function click(name)
  local control = assert(controls[name], name)
  assert(control.enabled, name .. " is disabled")
  local action = control.onClick
  if type(action) == "string" then action = _G[action] end
  action()
end

click("Viaduct")
assert(#calls == 0)
click("Discard")
assert(#calls == 0 and not controls["Apply changes"].enabled)
click("Viaduct")
rejectedAction = "color-scheme-set"
click("Apply changes")
assert(table.concat(calls, ",") == "theme-mode-set,color-scheme-set,theme-mode-set")
assert(settings["theme.mode"] == "light" and settings["theme.custom_palette"] == "Paper")
assert(controls["Viaduct · Pending"].enabled)
calls = {}
click("Apply changes")
assert(settings["theme.mode"] == "dark" and settings["theme.custom_palette"] == "Viaduct")
assert(appliedWallpaper == "/fixture/paper-left.svg")
assert(settings["dock.pinned"] == "favorite fixture" and settings["desktop_widgets.widget.fixture.cx"] == 120)
appliedWallpaper = "/fixture/personal-new.png"
click("Undo last")
assert(settings["theme.mode"] == "light" and settings["theme.custom_palette"] == "Paper")
assert(appliedWallpaper == "/fixture/personal-new.png")

click("Viaduct")
click("Apply changes")
settings["theme.custom_palette"] = "Tidal"
onConfigChanged()
calls = {}
click("Undo last")
assert(#calls == 0 and settings["theme.custom_palette"] == "Tidal")
print("STUDIO scope, partial failure, discard and stale undo passed.")
