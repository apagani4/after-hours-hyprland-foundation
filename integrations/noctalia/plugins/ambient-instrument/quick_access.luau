local contract = require("./widget_contract.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end

local function validId(value)
  return type(value) == "string" and #value > 0 and #value <= 160
    and value:match("^[%w_.+%-]+$") ~= nil
end

local function launch(appId)
  if not noctalia.commandExists("gtk-launch") then
    noctalia.notifyError(tr("launch_error"), tr("gtk_launch_missing"))
    return
  end
  local accepted = noctalia.runAsync({ "gtk-launch", appId }, function(result)
    if result.exitCode ~= 0 then noctalia.notifyError(tr("launch_error"), appId) end
  end)
  if not accepted then noctalia.notifyError(tr("launch_error"), appId) end
end

local function displayName(appId)
  local name = appId:gsub("%.desktop$", ""):match("([^%.]+)$") or appId
  return name:sub(1, 1):upper() .. name:sub(2)
end

function update()
  noctalia.setUpdateInterval(15000)
  local pins = noctalia.getSetting("dock.pinned") or {}
  local apps, seen = {}, {}
  for _, appId in ipairs(type(pins) == "table" and pins or {}) do
    if validId(appId) and not seen[appId] then
      seen[appId] = true
      table.insert(apps, appId)
    end
    if #apps >= 6 then break end
  end
  contract.setVisible(#apps > 0)
  local children = {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "apps", size = 17, color = "primary" }),
      ui.label({ text = tr("quick_access_title"), fontSize = 13, fontWeight = "bold", flexGrow = 1 }),
    }),
  }
  if #apps == 0 then
    table.insert(children, ui.label({ text = tr("quick_access_empty"), fontSize = 11,
      color = "on_surface_variant", maxLines = 2 }))
  else
    local buttons = {}
    for _, appId in ipairs(apps) do
      local iconPath = noctalia.appIconPath(appId, 36)
      local icon = iconPath and ui.image({ path = iconPath, width = 32, height = 32, fit = "contain" })
        or ui.glyph({ name = "apps", size = 22, color = "on_surface_variant" })
      table.insert(buttons, ui.column({ key = "quick:" .. appId, gap = 3, align = "center", flexGrow = 1 }, {
        ui.column({ width = 40, height = 40, fill = "surface_container_low", radius = 8,
          align = "center", justify = "center", tooltip = appId,
          onClick = function() launch(appId) end }, { icon }),
        ui.label({ text = displayName(appId), fontSize = 9,
          color = "on_surface_variant", maxLines = 1 }),
      }))
    end
    table.insert(children, ui.row({ gap = 7, align = "center", justify = "space_between" }, buttons))
  end
  desktopWidget.render(ui.column(contract.merge({ gap = 6, align = "stretch" }), children))
end

function onConfigChanged() update() end

update()
