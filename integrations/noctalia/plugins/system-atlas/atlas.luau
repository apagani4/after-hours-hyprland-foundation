-- After Hours System Atlas.
--
-- This widget deliberately consumes Noctalia's shared monitor service. It
-- never shells out to a host command and it never invents a value when a
-- sensor is unavailable. CPU and RAM are the compact baseline; the optional
-- rows opt into the corresponding native probes only when requested.

local history = { cpu = {}, ram = {} }
local lastSample = nil
local gpuRequested = false

local function number(value)
  return type(value) == "number" and value == value and value or nil
end

local function clamp(value)
  value = number(value) or 0
  return math.max(0, math.min(100, value))
end

local function percent(value)
  return string.format("%.0f%%", clamp(value))
end

local function megabytes(value)
  value = number(value) or 0
  if value >= 1024 then return string.format("%.1f GB", value / 1024) end
  return string.format("%.0f MB", value)
end

local function bytesPerSecond(value)
  value = number(value) or 0
  if value >= 1024 * 1024 then return string.format("%.1f MB/s", value / (1024 * 1024)) end
  if value >= 1024 then return string.format("%.0f KB/s", value / 1024) end
  return string.format("%.0f B/s", value)
end

local function push(values, value)
  if value == nil then return end
  table.insert(values, clamp(value) / 100)
  if #values > 24 then table.remove(values, 1) end
end

local function requestGpu(enabled)
  if enabled == gpuRequested then return end
  gpuRequested = enabled
  noctalia.setGpuMonitoring(enabled)
end

local function meter(label, value, detail, color)
  local progress = clamp(value)
  return ui.column({ gap = 3, flexGrow = 1, align = "stretch" }, {
    ui.row({ align = "center", justify = "space_between" }, {
      ui.label({ text = label, fontSize = 11, color = "on_surface_variant" }),
      ui.label({ text = detail or percent(value), fontSize = 11, fontWeight = "medium", color = "on_surface" }),
    }),
    ui.progress({ progress = progress / 100, fill = color or "primary", track = "outline_variant/0.44",
      radius = 3, height = 5 }),
  })
end

local function ring(label, value, detail, color)
  return ui.column({ gap = 3, align = "center", width = 58 }, {
    ui.ring({ progress = clamp(value) / 100, fill = color or "primary", track = "outline_variant/0.42",
      thickness = 3, width = 42, height = 42 }),
    ui.label({ text = label, fontSize = 10, color = "on_surface_variant" }),
    ui.label({ text = detail or percent(value), fontSize = 11, fontWeight = "medium", color = "on_surface" }),
  })
end

local function graph()
  if #history.cpu < 2 then return ui.box({ height = 28 }) end
  return ui.graph({ values = history.cpu, values2 = history.ram, color = "primary", color2 = "secondary",
    lineWidth = 2, fillOpacity = 0.12, height = 30, flexGrow = 1 })
end

local function optionalRows(stats, showGpu, showStorage, showNetwork)
  local rows = {}
  local cpuTemp = number(stats.cpu and stats.cpu.tempC)
  if cpuTemp ~= nil then
    table.insert(rows, ui.row({ gap = 6, align = "center" }, {
      ui.glyph({ name = "temperature", size = 14, color = "tertiary" }),
      ui.label({ text = noctalia.tr("atlas.cpu_temperature"), fontSize = 10, color = "on_surface_variant" }),
      ui.label({ text = string.format("%.0f°C", cpuTemp), fontSize = 11, fontWeight = "medium" }),
    }))
  end

  if showGpu and stats.gpu then
    local gpuUse = number(stats.gpu.usagePercent)
    local gpuTemp = number(stats.gpu.tempC)
    if gpuUse ~= nil then
      table.insert(rows, meter("GPU", gpuUse, percent(gpuUse), "secondary"))
    elseif gpuTemp ~= nil then
      table.insert(rows, ui.row({ gap = 6, align = "center" }, {
        ui.glyph({ name = "temperature", size = 14, color = "secondary" }),
        ui.label({ text = noctalia.tr("atlas.gpu_temperature"), fontSize = 10, color = "on_surface_variant" }),
        ui.label({ text = string.format("%.0f°C", gpuTemp), fontSize = 11, fontWeight = "medium" }),
      }))
    end
  end

  if showStorage then
    local disk = noctalia.diskStats("/")
    if disk then
      table.insert(rows, meter("Storage", disk.usagePercent,
        string.format("%.0f%% · %s free", disk.usagePercent, megabytes(disk.freeBytes / (1024 * 1024))), "tertiary"))
    end
  end

  if showNetwork and stats.net then
    local rx = bytesPerSecond(stats.net.rxBytesPerSec)
    local tx = bytesPerSecond(stats.net.txBytesPerSec)
    table.insert(rows, ui.column({ gap = 3, flexGrow = 1, align = "stretch" }, {
      ui.row({ align = "center", justify = "space_between" }, {
        ui.label({ text = "Network", fontSize = 11, color = "on_surface_variant" }),
        ui.label({ text = "↓ " .. rx .. "  ↑ " .. tx, fontSize = 11, fontWeight = "medium", color = "on_surface" }),
      }),
    }))
  end
  return rows
end

local function unavailable()
  desktopWidget.setVisible(true)
  desktopWidget.render(ui.row({ gap = 10, padding = 10, align = "center", fill = "surface_container/0.55", radius = 14 }, {
    ui.glyph({ name = "activity", size = 22, color = "on_surface_variant" }),
    ui.column({ gap = 2, align = "start" }, {
      ui.label({ text = noctalia.tr("atlas.unavailable"), fontSize = 12, fontWeight = "medium" }),
      ui.label({ text = noctalia.tr("atlas.enable_monitor"), fontSize = 10, color = "on_surface_variant", maxLines = 2 }),
    }),
  }))
end

function update()
  local density = noctalia.getConfig("density") == "expanded" and "expanded" or "compact"
  local showGpu = noctalia.getConfig("show_gpu") == true
  local showStorage = noctalia.getConfig("show_storage") == true
  local showNetwork = noctalia.getConfig("show_network") == true
  requestGpu(showGpu)
  noctalia.setUpdateInterval(2000)

  local stats = noctalia.systemStats()
  if not stats or not stats.cpu or not stats.ram then
    unavailable()
    return
  end

  local sampledAt = number(stats.sampledAtMs)
  if sampledAt == nil or sampledAt ~= lastSample then
    lastSample = sampledAt
    push(history.cpu, stats.cpu.usagePercent)
    push(history.ram, stats.ram.usagePercent)
  end

  local cpu = clamp(stats.cpu.usagePercent)
  local ram = clamp(stats.ram.usagePercent)
  local cpuDetail = percent(cpu)
  local ramDetail = percent(ram) .. " · " .. megabytes(stats.ram.usedMb) .. " / " .. megabytes(stats.ram.totalMb)
  local extras = optionalRows(stats, showGpu, showStorage, showNetwork)

  if density == "compact" then
    desktopWidget.setVisible(true)
    desktopWidget.render(ui.row({ gap = 12, padding = 10, align = "center", fill = "surface_container/0.55", radius = 14 }, {
      ring("CPU", cpu, cpuDetail, "primary"),
      ring("RAM", ram, percent(ram), "secondary"),
      ui.column({ gap = 5, flexGrow = 1, align = "stretch" }, {
        ui.row({ gap = 6, align = "center", justify = "space_between" }, {
          ui.label({ text = noctalia.tr("atlas.title"), fontSize = 12, fontWeight = "medium", flexGrow = 1 }),
          ui.label({ text = "· " .. ramDetail, fontSize = 10, color = "on_surface_variant", maxWidth = 180, maxLines = 1 }),
        }),
        graph(),
      }),
    }))
    return
  end

  local body = {
    ui.row({ gap = 10, align = "center" }, {
      ui.column({ gap = 2, flexGrow = 1, align = "start" }, {
        ui.label({ text = noctalia.tr("atlas.title"), fontSize = 15, fontWeight = "bold" }),
        ui.label({ text = "CPU " .. cpuDetail .. " · RAM " .. percent(ram), fontSize = 10, color = "on_surface_variant" }),
      }),
      ui.label({ text = noctalia.tr("atlas.live"), fontSize = 10, color = "primary", fontWeight = "medium" }),
    }),
    ui.row({ gap = 12, align = "center" }, {
      meter("CPU", cpu, cpuDetail, "primary"),
      meter("RAM", ram, ramDetail, "secondary"),
    }),
    graph(),
  }
  if #extras > 0 then
    table.insert(body, ui.row({ gap = 12, align = "start" }, extras))
  end
  desktopWidget.setVisible(true)
  desktopWidget.render(ui.column({ gap = 9, padding = 12, align = "stretch", fill = "surface_container/0.55", radius = 16 }, body))
end

function onConfigChanged()
  update()
end

function onExit()
  requestGpu(false)
end

update()
