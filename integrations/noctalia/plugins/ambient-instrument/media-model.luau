local media = {}

function media.statusLabel(player)
  local status = player and player.status or "Stopped"
  local key = status == "Playing" and "playing" or status == "Paused" and "paused" or "stopped"
  return noctalia.tr("media." .. key)
end

function media.artist(player)
  local names = {}
  for _, name in ipairs(player.artists or {}) do
    if type(name) == "string" and name ~= "" then table.insert(names, name) end
  end
  return #names > 0 and table.concat(names, ", ") or (player.identity or "")
end

function media.artPath(url)
  if type(url) ~= "string" or url:sub(1, 8) ~= "file:///" or #url > 4096 then return nil end
  local path = url:sub(8):gsub("%%(%x%x)", function(byte) return string.char(tonumber(byte, 16)) end)
  if path:find("%c") or path:sub(1, 1) ~= "/" or path:sub(1, 2) == "//" then return nil end
  -- Probe image formats, excluding paths to arbitrary devices and streams.
  if not path:lower():match("%.([%w]+)$") then return nil end
  local ext = path:lower():match("%.([%w]+)$")
  if not ({png = true, jpg = true, jpeg = true, webp = true, svg = true, avif = true})[ext] then return nil end
  return path
end

function media.artwork(player, size)
  local path = media.artPath(player.artUrl)
  local info = path and noctalia.fileInfo(path)
  local children = {
    ui.column({ width = size, height = size, align = "center", justify = "center",
      fill = "surface_container_high", radius = 6 }, {
      ui.glyph({ name = "vinyl", size = math.max(20, size * 0.34), color = "on_surface_variant" }),
    }),
  }
  if info and not info.isDir and info.size > 0 and info.size <= 16 * 1024 * 1024 then
    table.insert(children, ui.image({ path = path, width = size, height = size, radius = 6,
      fit = "cover", translateY = -size }))
  end
  return ui.column({ key = "cover", width = size, height = size, align = "start", clip = true }, children)
end

function media.clock(ms)
  if not ms or ms < 0 then return "—" end
  local seconds = math.floor(ms / 1000)
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function media.progress(player)
  local length, position = player.lengthMs or 0, player.positionMs or 0
  if length <= 0 then return nil, media.clock(position) end
  return math.max(0, math.min(1, position / length)), media.clock(position) .. " / " .. media.clock(length)
end

function media.command(player, action)
  -- A queued click should not act on a different active player.
  local latest = noctalia.mediaPlayer()
  if not latest or latest.busName ~= player.busName or latest.canControl ~= true then return end
  local enabled = action == "next" and latest.canGoNext
    or action == "previous" and latest.canGoPrevious
    or action == "pause" and latest.status == "Playing" and latest.canPause
    or action == "play" and latest.status ~= "Playing" and latest.canPlay
  if enabled then noctalia.runAsync({ "noctalia", "msg", "media", action }) end
end

function media.controls(player, size, transportVariant, playVariant)
  local playing = player.status == "Playing"
  local canPlay = playing and player.canPause == true or (not playing and player.canPlay == true)
  local function button(action, glyph, tooltip, canAct, variant)
    return ui.button({ glyph = glyph, tooltip = tooltip, controlSize = size, variant = variant or "ghost",
      enabled = canAct == true, onClick = function() media.command(player, action) end })
  end
  if player.canControl ~= true then return nil end
  return ui.row({ gap = 2, align = "center" }, {
    button("previous", "player-skip-back", noctalia.tr("media.previous"), player.canGoPrevious, transportVariant),
    button(playing and "pause" or "play", playing and "player-pause" or "player-play",
      playing and noctalia.tr("media.pause") or noctalia.tr("media.play"), canPlay, playVariant or "secondary"),
    button("next", "player-skip-forward", noctalia.tr("media.next"), player.canGoNext, transportVariant),
  })
end

return media
