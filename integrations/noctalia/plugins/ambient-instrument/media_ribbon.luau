-- After Hours contextual media surface for the native bar.
--
-- The host supplies the attached panel chrome and reveal animation. This tree
-- deliberately supplies content rather than another card: one artwork plane,
-- one information rail and one transport rail continue the material of the
-- bar group instead of nesting a generic rectangle inside it.

local function safe(value)
  return value == nil and "" or tostring(value)
end

local function artistLine(player)
  if player == nil or player.artists == nil then
    return ""
  end
  local names = {}
  for _, artist in ipairs(player.artists) do
    table.insert(names, safe(artist))
  end
  return table.concat(names, ", ")
end

local function localArtwork(player)
  if player == nil or player.artUrl == nil or player.artUrl == "" then
    return nil
  end
  if string.sub(player.artUrl, 1, 8) == "file:///" then
    local path = string.gsub(string.sub(player.artUrl, 8), "%%(%x%x)", function(byte)
      return string.char(tonumber(byte, 16))
    end)
    if not string.find(path, "%z") then
      local info = noctalia.fileInfo(path)
      if info ~= nil and not info.isDir and info.size > 0 then
        return path
      end
    end
  end
  -- The surface never downloads remote artwork.
  return nil
end

local function clock(ms)
  if ms == nil or ms <= 0 then
    return "--:--"
  end
  local seconds = math.floor(ms / 1000)
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function playbackGlyph(player)
  return player ~= nil and player.status == "Playing" and "player-pause" or "player-play"
end

function previousTrack()
  noctalia.runAsync({ "noctalia", "msg", "media", "previous" })
end

function togglePlayback()
  noctalia.runAsync({ "noctalia", "msg", "media", "toggle" })
end

function nextTrack()
  noctalia.runAsync({ "noctalia", "msg", "media", "next" })
end

function closeRibbon()
  panel.close()
end

local function transport(player)
  return ui.row({ gap = 4, align = "center" }, {
    ui.button({ glyph = "player-skip-back", controlSize = "md", variant = "ghost", tooltip = "Previous track", onClick = "previousTrack" }),
    ui.button({ glyph = playbackGlyph(player), controlSize = "md", variant = "primary", tooltip = "Play or pause", onClick = "togglePlayback" }),
    ui.button({ glyph = "player-skip-forward", controlSize = "md", variant = "ghost", tooltip = "Next track", onClick = "nextTrack" }),
  })
end

local function artwork(player)
  local path = localArtwork(player)
  if path ~= nil then
    return ui.image({ path = path, width = 92, height = 92, radius = 14, fit = "cover", border = "primary/0.46", borderWidth = 1 })
  end
  return ui.box({ width = 92, height = 92, radius = 14, fill = "primary/0.16", border = "primary/0.42", borderWidth = 1 }, {
    ui.glyph({ name = "music-note", size = 27, color = "primary" }),
  })
end

function render()
  local player = noctalia.mediaPlayer()
  noctalia.setUpdateInterval(player == nil and 2500 or 1000)

  if player == nil then
    panel.render(ui.row({ gap = 12, padding = 12, align = "center", fill = "surface/0.94", radius = 12 }, {
      ui.glyph({ name = "music-off", size = 21, color = "on_surface_variant" }),
      ui.column({ gap = 3, align = "start", flexGrow = 1 }, {
        ui.label({ text = "No player active", fontSize = 15, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "Start music to use the contextual transport here.", fontSize = 11, color = "on_surface_variant", maxLines = 1 }),
      }),
      ui.button({ glyph = "close", controlSize = "sm", variant = "ghost", tooltip = "Close media surface", onClick = "closeRibbon" }),
    }))
    return
  end

  local title = safe(player.title)
  local artist = artistLine(player)
  local album = safe(player.album)
  local position = player.positionMs or 0
  local length = player.lengthMs or 0
  local progress = length > 0 and math.min(1, math.max(0, position / length)) or 0
  local state = player.status == "Playing" and "PLAYING" or player.status == "Paused" and "PAUSED" or "STOPPED"
  local subtitle = artist ~= "" and artist or safe(player.identity)

  panel.render(ui.row({ gap = 16, padding = 16, align = "center", fill = "surface/0.94", radius = 12 }, {
    ui.box({ width = 3, height = 92, radius = 2, fill = "primary" }),
    artwork(player),
    ui.column({ gap = 7, align = "start", flexGrow = 1, minWidth = 280 }, {
      ui.row({ align = "center", gap = 16 }, {
        ui.label({ text = state, fontSize = 11, fontWeight = "bold", color = "primary" }),
        ui.label({ text = clock(position) .. " / " .. clock(length), fontSize = 11, color = "on_surface_variant" }),
      }),
      ui.label({ text = title ~= "" and title or "Untitled", fontSize = 21, fontWeight = "bold", color = "on_surface", maxWidth = 360, maxLines = 1 }),
      ui.label({ text = subtitle, fontSize = 12, color = "on_surface_variant", maxWidth = 360, maxLines = 1 }),
      ui.label({ text = album, fontSize = 10, color = "primary", maxWidth = 360, maxLines = 1, visible = album ~= "" }),
      ui.progress({ progress = progress, fill = "primary", track = "outline_variant/0.55", marker = progress, markerColor = "tertiary", radius = 3, width = 320, height = 4 }),
    }),
    ui.column({ gap = 7, align = "center" }, {
      transport(player),
      ui.button({ glyph = "close", controlSize = "sm", variant = "ghost", tooltip = "Close media surface", onClick = "closeRibbon" }),
    }),
  }))
end

function onOpen(_context)
  render()
end

function onConfigChanged()
  render()
end
