-- After Hours System Atlas reads Noctalia's shared monitor snapshot.
-- Missing optional sensors stay absent; nothing is replaced with a fake zero.
local contract = require("./widget_contract.luau")
local history = { cpu = {}, ram = {} }
local lastSample = nil
local gpuRequested = false

local function number(value)
  return type(value) == "number" and value == value and value or nil
end

local function clamp(value)
  value = number(value)
  return value ~= nil and math.clamp(value, 0, 100) or nil
end

local function percent(value)
  local safe = clamp(value)
  return safe ~= nil and string.format("%.0f%%", safe) or noctalia.tr("atlas.sensor_unavailable")
end

local function megabytes(value)
  value = number(value)
  if value == nil then return noctalia.tr("atlas.sensor_unavailable") end
  if value >= 1024 then return string.format("%.1f GB", value / 1024) end
  return string.format("%.0f MB", value)
end

local function bytesPerSecond(value)
  value = number(value)
  if value == nil then return noctalia.tr("atlas.sensor_unavailable") end
  if value >= 1024 * 1024 then return string.format("%.1f MB/s", value / (1024 * 1024)) end
  if value >= 1024 then return string.format("%.0f KB/s", value / 1024) end
  return string.format("%.0f B/s", value)
end

local function push(values, value)
  value = clamp(value)
  if value == nil then return end
  table.insert(values, value / 100)
  if #values > 24 then table.remove(values, 1) end
end

local function requestGpu(enabled)
  if enabled == gpuRequested then return end
  local accepted = noctalia.setGpuMonitoring(enabled) == true
  gpuRequested = enabled and accepted or false
end

local function meter(label, value, detail, color)
  return ui.column({ gap = 3, flexGrow = 1, align = "stretch" }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = label, fontSize = 11, color = "on_surface_variant", maxLines = 1 }),
      ui.label({ text = detail or percent(value), fontSize = 11, fontWeight = "medium",
        color = "on_surface", maxLines = 1 }),
    }),
    ui.progress({ progress = value / 100, fill = color, track = "outline_variant/0.44",
      radius = 3, height = 5 }),
  })
end

local function ring(label, value, detail, color)
  return ui.column({ gap = 3, align = "center", width = 58 }, {
    ui.ring({ progress = value / 100, fill = color, track = "outline_variant/0.42",
      thickness = 3, width = 42, height = 42 }),
    ui.label({ text = label, fontSize = 10, color = "on_surface_variant", maxLines = 1 }),
    ui.label({ text = detail or percent(value), fontSize = 11, fontWeight = "medium",
      color = "on_surface", maxLines = 1 }),
  })
end

local function graph(ramColor)
  if #history.cpu < 2 then return ui.box({ width = 220, height = 26 }) end
  return ui.graph({ values = history.cpu, values2 = history.ram, color = "primary", color2 = ramColor,
    lineWidth = 2, fillOpacity = 0.12, width = 220, height = 30 })
end

local function seriesKey(label, color)
  return ui.row({ gap = 4, align = "center" }, {
    ui.box({ width = 6, height = 6, radius = 3, fill = color }),
    ui.label({ text = label, color = "on_surface", fontSize = 10 }),
  })
end

local function detailRow(icon, label, value, color)
  return ui.row({ gap = 8, align = "center" }, {
    ui.glyph({ name = icon, size = 15, color = color or "on_surface_variant" }),
    ui.label({ text = label, fontSize = 11, color = "on_surface_variant", flexGrow = 1, maxLines = 1 }),
    type(value) == "string"
      and ui.label({ text = value, fontSize = 11, fontWeight = "medium", color = "on_surface", maxLines = 1 })
      or value,
  })
end

local function optionalRows(stats, showGpu, showStorage, showNetwork)
  local details = {}
  local cpuTemp = number(stats.cpu and stats.cpu.tempC)
  if cpuTemp ~= nil then
    table.insert(details, detailRow("thermometer", noctalia.tr("atlas.cpu_temperature"),
      string.format("%.0f °C", cpuTemp), "tertiary"))
  end

  if showGpu and stats.gpu then
    -- v5.6 exposes one aggregate GPU snapshot, not an array of devices.
    local gpuUse, gpuTemp = number(stats.gpu.usagePercent), number(stats.gpu.tempC)
    local used, total = number(stats.gpu.vramUsedBytes), number(stats.gpu.vramTotalBytes)
    if gpuUse ~= nil or gpuTemp ~= nil or used ~= nil then
      local values = {}
      if gpuUse ~= nil then table.insert(values, percent(gpuUse)) end
      if gpuTemp ~= nil then table.insert(values, string.format("%.0f °C", gpuTemp)) end
      if used ~= nil then
        local memory = megabytes(used / (1024 * 1024))
        if total ~= nil and total > 0 then memory = memory .. " / " .. megabytes(total / (1024 * 1024)) end
        table.insert(values, memory)
      end
      table.insert(details, detailRow("device-desktop-analytics", noctalia.tr("atlas.gpu"),
        table.concat(values, " · "), "secondary"))
    end
  end

  if showStorage then
    local mounts = noctalia.diskMounts() or {}
    local shown = 0
    for _, mount in ipairs(mounts) do
      if shown >= 3 then break end
      if type(mount.path) == "string" and mount.path:sub(1, 1) == "/" then
        local disk = noctalia.diskStats(mount.path)
        local usage = number(disk and disk.usagePercent)
        local available = number(disk and (disk.availableBytes or disk.freeBytes))
        if usage ~= nil and available ~= nil then
          local value = string.format("%.0f%% · %s %s", math.clamp(usage, 0, 100),
            megabytes(available / (1024 * 1024)), noctalia.tr("atlas.free"))
          table.insert(details, detailRow("database", mount.path, value, "tertiary"))
          shown += 1
        end
      end
    end
    if shown == 0 then
      table.insert(details, detailRow("database", noctalia.tr("atlas.storage"),
        noctalia.tr("atlas.storage_unavailable"), "tertiary"))
    end
  end

  if showNetwork and stats.net then
    local total = ui.row({ gap = 10, align = "center" }, {
      ui.row({ gap = 3, align = "center" }, {
        ui.glyph({ name = "arrow-down", size = 13, color = "secondary" }),
        ui.label({ text = bytesPerSecond(stats.net.rxBytesPerSec), fontSize = 11, color = "on_surface", maxLines = 1 }),
      }),
      ui.row({ gap = 3, align = "center" }, {
        ui.glyph({ name = "arrow-up", size = 13, color = "tertiary" }),
        ui.label({ text = bytesPerSecond(stats.net.txBytesPerSec), fontSize = 11, color = "on_surface", maxLines = 1 }),
      }),
    })
    table.insert(details, detailRow("arrows-down-up", noctalia.tr("atlas.network"), total))
    local interfaces, names = stats.net.interfaces or {}, {}
    for name in pairs(interfaces) do table.insert(names, name) end
    table.sort(names)
    for index = 1, math.min(2, #names) do
      local name, item = names[index], interfaces[names[index]]
      local down, up = number(item and item.rxBytesPerSec), number(item and item.txBytesPerSec)
      if down ~= nil or up ~= nil then
        local value = (down ~= nil and "↓ " .. bytesPerSecond(down) or "—")
          .. " · " .. (up ~= nil and "↑ " .. bytesPerSecond(up) or "—")
        table.insert(details, detailRow("network", name, value))
      end
    end
  end
  return details
end

local function unavailable()
  contract.setVisible(false)
  desktopWidget.render(ui.row(contract.merge({ gap = 9, padding = 10 }), {
    ui.glyph({ name = "activity", size = 20, color = "on_surface_variant" }),
    ui.column({ gap = 2, align = "start" }, {
      ui.label({ text = noctalia.tr("atlas.unavailable"), fontSize = 12, fontWeight = "medium" }),
      ui.label({ text = noctalia.tr("atlas.enable_monitor"), fontSize = 10,
        color = "on_surface_variant", maxLines = 2 }),
    }),
  }))
end

function update()
  local legacy = noctalia.getConfig("density") == "expanded" and "bars" or "rings"
  local presentation = noctalia.getConfig("presentation") or "auto"
  if presentation == "auto" then presentation = legacy end
  local showGpu = noctalia.getConfig("show_gpu") == true
  local showStorage = noctalia.getConfig("show_storage") == true
  local showNetwork = noctalia.getConfig("show_network") == true
  local showHistory = noctalia.getConfig("show_history") ~= false
  requestGpu(showGpu)
  noctalia.setUpdateInterval(2000)

  local stats = noctalia.systemStats()
  local cpuUsage = number(stats and stats.cpu and stats.cpu.usagePercent)
  local ramUsage = number(stats and stats.ram and stats.ram.usagePercent)
  if cpuUsage == nil or ramUsage == nil then
    history = { cpu = {}, ram = {} }
    lastSample = nil
    unavailable()
    return
  end

  local sampledAt = number(stats.sampledAtMs)
  if sampledAt ~= nil and sampledAt ~= lastSample then
    lastSample = sampledAt
    push(history.cpu, cpuUsage)
    push(history.ram, ramUsage)
  end
  local cpu, ram = clamp(cpuUsage), clamp(ramUsage)
  local extras = optionalRows(stats, showGpu, showStorage, showNetwork)
  contract.setVisible(true)

  if presentation == "rings" then
    local ramColor = noctalia.getColor("primary") == noctalia.getColor("secondary") and "tertiary" or "secondary"
    desktopWidget.render(ui.column(contract.merge({ gap = 8, align = "stretch" }), {
      ui.label({ text = noctalia.tr("atlas.title"), fontSize = 14,
        fontWeight = "medium", color = "on_surface", maxLines = 1 }),
      ui.row({ gap = 12, align = "center" }, {
        ring("CPU", cpu, percent(cpu), "primary"),
        ring("RAM", ram, percent(ram), ramColor),
        showHistory and ui.column({ gap = 4, padding = 6, radius = 6, fill = "surface_container_low" }, {
          ui.row({ gap = 8, align = "center" }, {
            seriesKey("CPU", "primary"),
            seriesKey("RAM", ramColor),
            ui.label({ text = "0–100%", color = "on_surface_variant", fontSize = 10 }),
          }),
          graph(ramColor),
        }) or nil,
      }),
    }))
    return
  end

  local body = {
    ui.row({ gap = 10, align = "center" }, {
      ui.label({ text = noctalia.tr("atlas.title"), fontSize = 15, fontWeight = "bold", flexGrow = 1 }),
      ui.label({ text = noctalia.tr("atlas.live"), fontSize = 10,
        color = "primary", fontWeight = "medium" }),
    }),
    ui.row({ gap = 12, align = "center" }, {
      meter("CPU", cpu, percent(cpu), "primary"),
      meter("RAM", ram, percent(ram), "secondary"),
    }),
  }
  for _, extra in ipairs(extras) do table.insert(body, extra) end
  if showHistory and #extras == 0 then table.insert(body, graph()) end
  desktopWidget.render(ui.column(contract.merge({ gap = 9, padding = 8, align = "stretch" }), body))
end

function onConfigChanged() update() end

function onExit()
  if gpuRequested then noctalia.setGpuMonitoring(false); gpuRequested = false end
end

update()
