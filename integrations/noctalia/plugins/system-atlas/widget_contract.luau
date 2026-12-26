-- Shared presentation vocabulary for After Hours desktop widgets.
-- Noctalia Settings remains authoritative for placement and box geometry.
local contract = {}
contract.grid = require("./widget_grid.luau")

contract.visibilityModes = { "always", "desktop_empty", "hide_when_inactive" }

local function number(value, fallback, low, high)
  if type(value) ~= "number" or value ~= value then return fallback end
  return math.clamp(value, low, high)
end

function contract.density()
  local value = noctalia.getConfig("presentation_density")
  if value == "compact" or value == "editorial" then return value end
  return "normal"
end

function contract.spacing()
  local density = contract.density()
  if density == "compact" then return 5, 8 end
  if density == "editorial" then return 12, 16 end
  return 8, 12
end

function contract.surfaceProps()
  local surface = noctalia.getConfig("surface") or "matte"
  local opacity = number(noctalia.getConfig("surface_opacity"), 0.88, 0.35, 1)
  local radius = number(noctalia.getConfig("surface_radius"), 12, 0, 28)
  local gap, padding = contract.spacing()
  local props = { gap = gap, padding = padding, radius = radius, align = "stretch" }
  if surface == "matte" then
    props.fill = "surface_container_high"
  elseif surface == "translucent" then
    props.fill = "surface_container/" .. string.format("%.2f", opacity)
  end
  return props
end

function contract.merge(base)
  local props = contract.surfaceProps()
  for key, value in pairs(base or {}) do props[key] = value end
  return props
end

function contract.wrap(tree)
  return ui.column(contract.surfaceProps(), { tree })
end

function contract.shouldShow(mode, hasContent, desktopIsEmpty)
  if mode == "hide_when_inactive" then return hasContent == true end
  if mode == "desktop_empty" then
    -- Noctalia 5.6 exposes compositor change events but not a per-widget
    -- output plus current-window snapshot. Keep the widget visible until a
    -- trustworthy host-provided state exists; never guess from stale events.
    if desktopIsEmpty == nil then return true end
    return desktopIsEmpty == true
  end
  return true
end

function contract.setVisible(hasContent)
  local mode = noctalia.getConfig("visibility") or "always"
  desktopWidget.setVisible(contract.shouldShow(mode, hasContent, nil))
end

return contract
