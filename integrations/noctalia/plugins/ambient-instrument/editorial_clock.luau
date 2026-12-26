local contract = require("./widget_contract.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end

local function hasClock(items)
  for _, item in ipairs(type(items) == "table" and items or {}) do
    if item == "clock" then return true end
  end
  return false
end

local function barHasClock()
  local bars = noctalia.getSetting("bar") or {}
  for _, name in ipairs(bars.order or {}) do
    local bar = bars[name]
    if type(bar) == "table" then
      if hasClock(bar.start) or hasClock(bar.center) or hasClock(bar["end"]) then return true end
      for _, group in ipairs(bar.capsule_group or {}) do
        if hasClock(group.members) then return true end
      end
    end
  end
  return false
end

function update()
  local showSeconds = noctalia.getConfig("show_seconds") == true
  local format24 = noctalia.getConfig("format_24h") ~= false
  local hideIfBarClock = noctalia.getConfig("hide_if_bar_clock") == true
  local showDate = noctalia.getConfig("show_date") ~= false
  local pattern = format24 and (showSeconds and "%H:%M:%S" or "%H:%M")
    or (showSeconds and "%I:%M:%S %p" or "%I:%M %p")
  local period = showSeconds and 1000 or 60000
  noctalia.setUpdateInterval(math.max(25, period - noctalia.nowMs() % period + 15))
  desktopWidget.setWantsSecondTicks(showSeconds)
  contract.setVisible(not hideIfBarClock or not barHasClock())
  local size = contract.density() == "editorial" and 72
    or (contract.density() == "compact" and 48 or 60)
  local children = {
    ui.label({ text = noctalia.formatTime("{:" .. pattern .. "}"), fontSize = size,
      fontWeight = "bold", color = "on_surface", maxLines = 1 }),
  }
  if showDate then
    table.insert(children, ui.label({ text = noctalia.formatTime("%A · %d %B"), fontSize = 15,
      color = "on_surface_variant", maxLines = 1 }))
  end
  desktopWidget.render(ui.column(contract.merge({ gap = 2, align = "start" }), children))
end

function onConfigChanged() update() end

update()
