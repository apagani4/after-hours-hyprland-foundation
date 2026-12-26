local model = dofile("integrations/noctalia/plugins/ambient-instrument/workspace-model.luau")

local left = { id = 1, name = "Left", x = -864, y = -100, width = 1920, height = 1080,
  transform = 1, scale = 1.25, activeWorkspace = { id = 4, name = "4" } }
local right = { id = 2, name = "Right", x = 0, y = 0, width = 1366, height = 768,
  transform = 0, scale = 1, focused = true, activeWorkspace = { id = 2, name = "2" } }
local client = { address = "0xaaaa", pid = 124, mapped = true, initialClass = "client",
  at = {-884, -120}, size = {452, 660}, workspace = { id = 4 }, title = "A long title" }

local screen = model.monitorBounds(left)
assert(screen.w == 864 and screen.h == 1536)
local tile = assert(model.project(client, screen, 216, 384))
assert(tile.x == 0 and tile.y == 0 and tile.w == 108 and tile.h == 160)
assert(model.project(client, model.monitorBounds(right), 200, 200) == nil)
assert(model.project({at = {0, 0}, size = {5, 5}, hidden = true}, screen, 200, 200) == nil)
local snapshot = model.snapshot({ right, left }, {
  { id = 3, name = "Notes", monitor = right.name },
  { id = 4, name = "4", monitor = left.name },
}, { client }, client)
assert(snapshot.current == "2")
assert(snapshot.focused == client.address)
assert(snapshot.workspaces[1].key == "4" and snapshot.workspaces[1].active)
assert(#snapshot.workspaces[1].windows == 1)
assert(snapshot.workspaces[2].key == "2" and snapshot.workspaces[2].active)
assert(#snapshot.workspaces[2].windows == 0)
assert(snapshot.workspaces[3].name == "Notes" and not snapshot.workspaces[3].active)
local visible = model.activeWorkspaces(snapshot)
assert(#visible == 2 and visible[1].key == "4" and visible[2].key == "2")
assert(model.firstFreeWorkspaceId(snapshot) == 1)

-- Hyprland's focusHistoryID 0 is newest. Ties and missing ranks stay stable
-- by address so the quick switcher never depends on Lua table iteration order.
local recentA = { address = "0x0010", pid = 131, mapped = true, initialClass = "RecentA",
  class = "RecentA", focusHistoryID = 1, workspace = { id = 2 }, title = "Recently focused A" }
local recentB = { address = "0x0020", pid = 132, mapped = true, initialClass = "RecentB",
  class = "RecentB", focusHistoryID = 0, workspace = { id = 4 }, title = "Newest window" }
local recentC = { address = "0x0005", pid = 133, mapped = true, initialClass = "RecentC",
  class = "RecentC", focusHistoryID = 1, workspace = { id = 4 }, title = "Recently focused C" }
local recentView = model.snapshot({ right, left }, {
  { id = 2, name = "2", monitor = right.name }, { id = 4, name = "4", monitor = left.name },
}, { recentA, recentB, recentC }, recentB)
local recent = model.recentWindows(recentView)
assert(#recent == 3 and recent[1].window.address == "0x0020"
  and recent[2].window.address == "0x0005" and recent[3].window.address == "0x0010")
assert(recent[1].workspace.key == "4" and recent[2].workspace.key == "4")

-- A fullscreen XWayland client with an empty initialClass still has a useful
-- compositor class and remains eligible for the regular workspace overview.
local xclient = { address = "0xbbbb", pid = 125, mapped = true, initialClass = "", class = "SyntheticX11",
  xwayland = true, fullscreen = 2, at = {20, 30}, size = {900, 600}, workspace = { id = 2 }, title = "XWayland fixture" }
local xview = model.snapshot({ right }, { { id = 2, name = "2", monitor = right.name } }, { xclient }, xclient)
assert(#xview.workspaces[1].windows == 1 and xview.workspaces[1].windows[1].fullscreen == 2)
assert(model.token(xclient) == "0xbbbb:125:SyntheticX11")
assert(model.action("focus", xclient) ~= nil)

-- True-fullscreen XWayland clients use the initial class when present, the
-- compositor class otherwise, and remain visible on a monitor with a negative
-- origin alongside an ordinary tiled client in the same workspace.
local negative = { id = 3, name = "Review-A", x = -1920, y = 0, width = 1920, height = 1080,
  transform = 0, scale = 1, activeWorkspace = { id = 2, name = "2" } }
local fullscreenNegative = { address = "0xdddd", pid = 127, mapped = true, initialClass = "",
  class = "FullscreenGame", xwayland = true, floating = true, fullscreen = 2,
  at = {-1920, 0}, size = {1920, 1080}, workspace = { id = 2 }, title = "Synthetic game" }
local tiledNegative = { address = "0xeeee", pid = 128, mapped = true, initialClass = "TiledHelper",
  class = "TiledHelper", xwayland = true, floating = false, fullscreen = 0,
  at = {-1920, 0}, size = {900, 1080}, workspace = { id = 2 }, title = "Synthetic tiled helper" }
local negativeView = model.snapshot({ negative }, {
  { id = 2, name = "2", monitor = negative.name },
}, { fullscreenNegative, tiledNegative }, fullscreenNegative)
assert(#negativeView.workspaces == 1 and #negativeView.workspaces[1].windows == 2)
assert(negativeView.workspaces[1].monitor == negative)
assert(negativeView.workspaces[1].windows[1].fullscreen == 2
  or negativeView.workspaces[1].windows[2].fullscreen == 2)
local projected = assert(model.project(fullscreenNegative, model.monitorBounds(negative), 480, 270))
assert(projected.x == 0 and projected.y == 0 and projected.w == 480 and projected.h == 270)

-- The minimized workspace gets a separate restore tray with origin metadata,
-- rather than vanishing from the ordinary desktop list.
local minimized = { address = "0xcccc", pid = 126, mapped = true, initialClass = "SyntheticMinimized",
  class = "SyntheticMinimized", at = {40, 50}, size = {500, 300},
  workspace = { id = -1337, name = "special:after-hours-minimized" }, title = "Hidden test window" }
local origin = { pid = 126, workspaceId = 4, workspaceName = "4", monitor = "Left" }
local withTray = model.snapshot({ right }, {
  { id = 2, name = "2", monitor = right.name },
  { id = -1337, name = "special:after-hours-minimized", monitor = right.name, type = "special" },
}, { xclient, minimized }, xclient, { [minimized.address] = origin })
assert(#withTray.workspaces == 1 and #withTray.workspaces[1].windows == 1)
assert(#withTray.minimized == 1 and withTray.minimized[1].originWorkspace == "4"
  and withTray.minimized[1].originMonitor == "Left")
local minimizedWithoutOrigin = { address = minimized.address, pid = minimized.pid, mapped = minimized.mapped,
  initialClass = minimized.initialClass, class = minimized.class, at = minimized.at, size = minimized.size,
  workspace = minimized.workspace, title = minimized.title }
local withoutOrigin = model.snapshot({ right }, { { id = 2, name = "2", monitor = right.name } },
  { minimizedWithoutOrigin }, xclient)
assert(#withoutOrigin.minimized == 1 and withoutOrigin.minimized[1].originWorkspace == ""
  and withoutOrigin.minimized[1].originMonitor == "")

-- Hyprland special workspaces such as special:magic may expose id=null. Keep
-- their clients visible and focusable without making the special workspace a
-- normal destination or mixing it with the minimization tray.
local magic = { address = "0xdddd", pid = 129, mapped = true, initialClass = "SpecialFixture",
  class = "SpecialFixture", at = {30, 40}, size = {420, 280},
  workspace = { id = nil, name = "special:magic" }, title = "Synthetic special window" }
local specialView = model.snapshot({ right }, {
  { id = 2, name = "2", monitor = right.name },
  { id = nil, name = "special:magic", monitor = right.name, type = "special" },
}, { magic }, nil)
local specialWorkspace
for _, item in ipairs(specialView.workspaces) do
  if item.key == "special:magic" then specialWorkspace = item end
end
assert(specialWorkspace and specialWorkspace.special and #specialWorkspace.windows == 1)
assert(#model.activeWorkspaces(specialView) == 1 and #specialView.minimized == 0)
assert(model.action("workspace", nil, specialWorkspace) == nil)
assert(model.action("move", magic, specialWorkspace) == nil)
local specialFocus = model.action("focus", magic)
assert(specialFocus and specialFocus:find('w.workspace and w.workspace.name==', 1, true))
local specialWindow = { mapped = true, pid = magic.pid, initial_class = magic.initialClass,
  workspace = { id = nil, name = "special:magic" } }
local specialSent
local specialRun = assert(load(specialFocus, "focus special window", "t", { hl = {
  get_window = function() return specialWindow end,
  dsp = { focus = function(args) return args.window end },
  dispatch = function(args) specialSent = args end,
}, assert = assert }))
specialRun()
assert(specialSent == "address:0xdddd")
assert(model.action("workspace", nil, specialWorkspace) == nil)
assert(model.action("move", magic, snapshot.workspaces[1]) == nil)

-- Execute emitted Lua using test stubs. The same guard and dispatch must
-- share one evaluation, including when a class contains executable syntax.
client.initialClass = '";os.exit(95);--\nárbol'
local action = model.action("close", client)
local sent
local workspaceMonitorId = right.id
local window = { mapped = true, pid = client.pid, initial_class = client.initialClass,
  workspace = { id = client.workspace.id } }
local hl = {
  get_window = function(selector) assert(selector == "address:0xaaaa"); return window end,
  get_workspace = function(id)
    if id == 2 then return { id = id, name = "2", monitor = { id = workspaceMonitorId } } end
    return nil
  end,
  dsp = { window = {
    close = function(args) return args.window end,
    move = function(args) return args end,
    fullscreen = function(args)
      assert(args.window == "address:0xaaaa" and args.mode == "maximized" and not args.layout_aware)
      return args.action
    end,
  } },
  dispatch = function(args) sent = args end,
}
local execute = assert(load(action, "test", "t", { hl = hl, assert = assert }))
execute()
assert(sent == "address:0xaaaa")
window.pid = client.pid + 1
sent = nil
assert(not pcall(execute) and not sent)
window.pid = client.pid
client.fullscreen, window.fullscreen = 0, 0
local maximize = assert(load(model.action("maximize", client), "test", "t", { hl = hl, assert = assert }))
maximize()
assert(sent == "set")
client.fullscreen, window.fullscreen = 1, 1
local restore = assert(load(model.action("restore", client), "test", "t", { hl = hl, assert = assert }))
restore()
assert(sent == "unset")
window.fullscreen = 2
assert(not pcall(restore))
client.fullscreen = 2
assert(model.action("restore", client) == nil and model.action("maximize", client) == nil)
assert(model.action("workspace", nil, { id = 5, name = "5", monitor = { id = 0 } })
  :find("ws.monitor.id==0", 1, true))
local moveAcrossOutputs = assert(model.action("move", client, snapshot.workspaces[2]))
local move = assert(load(moveAcrossOutputs, "move workspace", "t", { hl = hl, assert = assert }))
move()
assert(sent.workspace == right.activeWorkspace.id and sent.follow == false)
workspaceMonitorId = left.id
sent = nil
assert(not pcall(move) and not sent)
workspaceMonitorId = right.id
window.workspace.id = 7
sent = nil
assert(not pcall(move) and not sent)
local newWorkspace = assert(model.action("new_workspace", nil, { monitor = left, newId = 7 }))
local dispatched = {}
local create = assert(load(newWorkspace, "new workspace", "t", {
  hl = { dsp = { focus = function(args) return args end },
    dispatch = function(args) table.insert(dispatched, args) end },
}))
create()
assert(#dispatched == 2 and dispatched[1].monitor == "Left" and dispatched[2].workspace == 7)
client.address = '0x1";x("'
assert(model.action("close", client) == nil)
assert(model.action("workspace", nil, { id = -8, special = true }) == nil)
print("Overview model: rotated and negative origins, clipping, active and empty entries, and guarded actions passed")

local item = { window = { title = "Crónica NOCTURNA", class = "Browser" },
  workspace = { key = "special:magic", name = "special:magic", monitor = { name = "Review-B" } } }
assert(model.matches(item, "CRONICA"))
assert(model.matches(item, "review-b"))
assert(model.matches(item, "special:magic"))
assert(not model.matches(item, "xyz"))
local candidates = model.iconCandidates({ class = "Synthetic Game", initialClass = "Game.Launcher" })
assert(candidates[1] == "Synthetic Game" and candidates[3] == "synthetic-game"
  and candidates[4] == "Game.Launcher")
assert(#model.iconCandidates({ class = "/tmp/example.png" }) == 0)
local page, pages, first, last = model.switcherPage(9, 12, 8)
assert(page == 2 and pages == 2 and first == 9 and last == 12)
assert(#model.recentWindows(specialView) == 1)
