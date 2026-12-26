local contract = require("./widget_contract.luau")

local function number(value)
  return type(value) == "number" and value == value and value or nil
end

local function gib(bytes)
  if bytes >= 1024 * 1024 * 1024 then return string.format("%.1f GB", bytes / (1024 * 1024 * 1024)) end
  return string.format("%.0f MB", bytes / (1024 * 1024))
end

local function render()
  noctalia.setUpdateInterval(15000)
  local rows, mounts = {}, noctalia.diskMounts() or {}
  for _, mount in ipairs(mounts) do
    if #rows >= 3 then break end
    if type(mount.path) == "string" and mount.path:sub(1, 1) == "/" then
      local disk = noctalia.diskStats(mount.path)
      local usage = number(disk and disk.usagePercent)
      local total = number(disk and disk.totalBytes)
      local free = number(disk and (disk.availableBytes or disk.freeBytes))
      if usage ~= nil and total ~= nil and total > 0 and free ~= nil then
        usage = math.clamp(usage, 0, 100)
        table.insert(rows, ui.column({ gap = 4, align = "stretch" }, {
          ui.row({ gap = 8, align = "center" }, {
            ui.label({ text = mount.path, fontSize = 10, color = "on_surface_variant", flexGrow = 1, maxLines = 1 }),
            ui.label({ text = string.format("%.0f%%", usage), fontSize = 12, fontWeight = "medium" }),
          }),
          ui.progress({ progress = usage / 100, fill = "tertiary", track = "outline_variant/0.4",
            radius = 3, height = 4 }),
          ui.label({ text = gib(total - free) .. " " .. noctalia.tr("atlas.used") .. " · "
            .. gib(free) .. " " .. noctalia.tr("atlas.free"), fontSize = 9,
            color = "on_surface_variant", maxLines = 1 }),
        }))
      end
    end
  end

  if #rows == 0 then
    contract.setVisible(false)
    desktopWidget.render(ui.row(contract.merge({ gap = 8 }), {
      ui.glyph({ name = "device-floppy", size = 17, color = "tertiary" }),
      ui.label({ text = noctalia.tr("atlas.storage_unavailable"), fontSize = 11,
        color = "on_surface_variant", maxLines = 2 }),
    }))
    return
  end
  contract.setVisible(true)
  desktopWidget.render(ui.column(contract.merge({ gap = 7, align = "stretch" }), rows))
end

function update() render() end
render()
