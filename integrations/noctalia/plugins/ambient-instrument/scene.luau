-- After Hours original desktop widget.
--
-- This is a music instrument, not a generic status card. The compact state
-- is deliberately quiet for everyday work; the expanded state gives the
-- artwork and record information enough room to become an ambient
-- composition. Both states use the real MPRIS service and remain hidden
-- when there is no player, unless the user opts into an idle state.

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

local function mediaImage(player)
  if player == nil or player.artUrl == nil or player.artUrl == "" then
    return nil
  end
  if string.sub(player.artUrl, 1, 7) == "file://" then
    return string.sub(player.artUrl, 8)
  end
  -- Remote artwork is intentionally not fetched by the desktop widget.
  return nil
end

local function duration(ms)
  if ms == nil or ms <= 0 then
    return "--:--"
  end
  local seconds = math.floor(ms / 1000)
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function controls(player, compact)
  return ui.row({ gap = compact and 2 or 5, align = "center" }, {
    ui.button({ glyph = "player-skip-back", controlSize = "sm", variant = "ghost", tooltip = "Previous track", onClick = "previousTrack" }),
    ui.button({ glyph = player.status == "Playing" and "player-pause" or "player-play", controlSize = compact and "sm" or "md", variant = "primary", tooltip = "Play or pause", onClick = "togglePlayback" }),
    ui.button({ glyph = "player-skip-forward", controlSize = "sm", variant = "ghost", tooltip = "Next track", onClick = "nextTrack" }),
  })
end

function togglePlayback()
  noctalia.runAsync({ "noctalia", "msg", "media", "toggle" })
end

function previousTrack()
  noctalia.runAsync({ "noctalia", "msg", "media", "previous" })
end

function nextTrack()
  noctalia.runAsync({ "noctalia", "msg", "media", "next" })
end

function update()
  local showSeconds = noctalia.getConfig("show_seconds") == true
  local sessionMode = noctalia.getenv("AFTER_HOURS_NOCTALIA_MODE")
  -- The private-alpha everyday preset deliberately gives ownership of media
  -- to the attached Media Ribbon. This is a session policy, not a Settings
  -- override, so user preferences remain intact when the session stops.
  local showMedia = sessionMode ~= "everyday" and noctalia.getConfig("show_media") ~= false
  local hideWhenIdle = noctalia.getConfig("hide_when_idle") == true
  local compact = noctalia.getConfig("compact_mode") == true
  local player = showMedia and noctalia.mediaPlayer() or nil

  -- Position is useful once per second, but an absent player should not keep
  -- a desktop widget hot. MPRIS change events still cause a fresh render.
  noctalia.setUpdateInterval(player == nil and 5000 or 1000)
  desktopWidget.setWantsSecondTicks(showSeconds)

  if player == nil and not showMedia then
    -- Everyday mode uses this widget as an ambient clock. Media belongs to
    -- the attached Media Ribbon, so the desktop does not repeat the same
    -- track or leave an empty "No music playing" card in the composition.
    local timePattern = showSeconds and "{:%H:%M:%S}" or "{:%H:%M}"
    local date = noctalia.formatTime("%A · %d %B")
    desktopWidget.setVisible(true)
    desktopWidget.render(ui.column({ gap = 4, padding = 18, align = "start" }, {
      ui.label({ text = noctalia.formatTime(timePattern), fontSize = 64, fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = date, fontSize = 12, color = "on_surface_variant" }),
    }))
    return
  end

  if player == nil and hideWhenIdle then
    desktopWidget.setVisible(false)
    return
  end
  desktopWidget.setVisible(true)

  local timePattern = showSeconds and "{:%H:%M:%S}" or "{:%H:%M}"
  local date = noctalia.formatTime("%A · %d %B")

  if player == nil then
    desktopWidget.render(ui.row({ gap = 12, padding = 12, fill = "surface_container/0.80", radius = 16, border = "outline_variant/0.42", borderWidth = 1 }, {
      ui.glyph({ name = "music-off", size = 20, color = "on_surface_variant" }),
      ui.column({ gap = 2, align = "start" }, {
        ui.label({ text = "No music playing", fontSize = 13, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = date, fontSize = 10, color = "on_surface_variant" }),
      }),
    }))
    return
  end

  local title = safe(player.title)
  local artists = artistLine(player)
  local album = safe(player.album)
  local subtitle = artists ~= "" and artists or safe(player.identity)
  local image = mediaImage(player)
  local position = player.positionMs or 0
  local length = player.lengthMs or 0
  local progress = length > 0 and math.min(1, math.max(0, position / length)) or 0
  local state = player.status == "Playing" and "PLAYING" or player.status == "Paused" and "PAUSED" or "STOPPED"
  local artSize = compact and 74 or 156
  local artwork = image ~= nil
    and ui.image({ path = image, width = artSize, height = artSize, radius = compact and 10 or 18, fit = "cover", border = "primary/0.42", borderWidth = 1 })
    or ui.box({ width = artSize, height = artSize, radius = compact and 10 or 18, fill = "primary/0.16", border = "primary/0.42", borderWidth = 1 })

  if compact then
    -- Compact is a single horizontal instrument: the cover is the only
    -- framed image and the controls share the same visual baseline.
    desktopWidget.render(ui.row({ gap = 14, padding = 12, fill = "surface_container/0.78", radius = 22, border = "outline_variant/0.40", borderWidth = 1 }, {
      artwork,
      ui.column({ gap = 4, align = "start", flexGrow = 1, minWidth = 220 }, {
        ui.row({ gap = 7, align = "center", justify = "space_between" }, {
          ui.label({ text = "NOW PLAYING", fontSize = 10, fontWeight = "bold", color = "primary" }),
          ui.label({ text = duration(position) .. " / " .. duration(length), fontSize = 10, color = "on_surface_variant" }),
        }),
        ui.label({ text = title ~= "" and title or "Untitled", fontSize = 17, fontWeight = "bold", color = "on_surface", maxWidth = 250, maxLines = 1 }),
        ui.label({ text = subtitle, fontSize = 12, color = "on_surface_variant", maxWidth = 250, maxLines = 1 }),
        ui.progress({ progress = progress, fill = "primary", track = "outline_variant/0.55", marker = progress, markerColor = "tertiary", radius = 3, width = 250, height = 4 }),
      }),
      controls(player, true),
    }))
    return
  end

  -- Expanded mode is deliberately not a larger copy of compact mode: the
  -- cover is a primary plane, while the record information is editorial and
  -- the controls sit on the same baseline as the progress marker.
  desktopWidget.render(ui.row({ gap = 20, padding = 18, fill = "surface/0.76", radius = 28, border = "primary/0.34", borderWidth = 1 }, {
    artwork,
    ui.column({ gap = 9, align = "start", flexGrow = 1, minWidth = 360 }, {
      ui.row({ gap = 8, align = "center", justify = "space_between" }, {
        ui.column({ gap = 2, align = "start" }, {
          ui.label({ text = "FIELD RECORD / MPRIS", fontSize = 10, fontWeight = "bold", color = "primary" }),
          ui.label({ text = date, fontSize = 11, color = "on_surface_variant" }),
        }),
        ui.label({ text = noctalia.formatTime(timePattern), fontSize = 32, fontWeight = "bold", color = "on_surface" }),
      }),
      ui.label({ text = title ~= "" and title or "Untitled", fontSize = 29, fontWeight = "bold", color = "on_surface", maxWidth = 390, maxLines = 1 }),
      ui.label({ text = subtitle, fontSize = 14, color = "on_surface_variant", maxWidth = 390, maxLines = 1 }),
      ui.label({ text = album, fontSize = 12, color = "primary", maxWidth = 390, maxLines = 1, visible = album ~= "" }),
      ui.progress({ progress = progress, fill = "primary", track = "outline_variant/0.55", marker = progress, markerColor = "tertiary", radius = 3, width = 390, height = 5 }),
      ui.row({ gap = 10, align = "center", justify = "space_between", width = 390 }, {
        ui.label({ text = duration(position), fontSize = 10, color = "on_surface_variant" }),
        controls(player, false),
        ui.label({ text = duration(length), fontSize = 10, color = "on_surface_variant" }),
      }),
    }),
  }))
end
