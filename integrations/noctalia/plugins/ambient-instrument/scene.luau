-- After Hours original desktop widget.
-- It is intentionally lazy: Noctalia creates it only when the user places it
-- on the desktop, and it reads MPRIS without starting a second media service.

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
  -- Keep the original contribution local and predictable. Remote artwork is
  -- intentionally not fetched by the desktop widget.
  return nil
end

local function duration(ms)
  if ms == nil or ms <= 0 then
    return "--:--"
  end
  local seconds = math.floor(ms / 1000)
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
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
  local showMedia = noctalia.getConfig("show_media") ~= false
  local hideWhenIdle = noctalia.getConfig("hide_when_idle") == true
  local compact = noctalia.getConfig("compact_mode") == true
  -- Seconds are opt-in. A minute clock does not need a per-second render
  -- tick, which keeps the hidden/idle desktop quiet without changing the
  -- media update path.
  desktopWidget.setWantsSecondTicks(showSeconds)
  local timePattern = showSeconds and "{:%H:%M:%S}" or "{:%H:%M}"
  local player = showMedia and noctalia.mediaPlayer() or nil
  local date = noctalia.formatTime("%A · %d %B")
  local mediaChildren = {}

  if player == nil and hideWhenIdle then
    desktopWidget.setVisible(false)
    return
  end
  desktopWidget.setVisible(true)

  if player ~= nil then
    local title = safe(player.title)
    local artists = artistLine(player)
    local album = safe(player.album)
    local subtitle = artists ~= "" and artists or safe(player.identity)
    local image = mediaImage(player)
    local artSize = compact and 58 or 86
    local artwork = image ~= nil and ui.image({ path = image, width = artSize, height = artSize, radius = compact and 12 or 14, fit = "cover" }) or ui.box({ width = artSize, height = artSize, radius = compact and 12 or 14, fill = "primary/0.22", border = "outline_variant/0.5", borderWidth = 1 })
    local position = player.positionMs or 0
    local length = player.lengthMs or 0
    local progress = length > 0 and math.min(1, math.max(0, position / length)) or 0
    local state = player.status == "Playing" and "PLAYING" or player.status == "Paused" and "PAUSED" or "STOPPED"
    local detailChildren = {
      ui.row({ gap = 8, align = "center" }, {
        ui.ring({ progress = progress, fill = "primary", track = "outline_variant/0.55", thickness = 3, width = compact and 24 or 30, height = compact and 24 or 30 }),
        ui.column({ gap = 1, align = "start" }, {
          ui.label({ text = state, fontSize = 10, fontWeight = "bold", color = "primary" }),
          ui.label({ text = safe(player.identity), fontSize = 10, color = "on_surface_variant", maxWidth = 180, maxLines = 1 }),
        }),
      }),
      ui.label({ text = title ~= "" and title or "Untitled", fontSize = compact and 15 or 18, fontWeight = "bold", color = "on_surface", maxWidth = compact and 250 or 310, maxLines = 1 }),
      ui.label({ text = subtitle, fontSize = compact and 11 or 12, color = "on_surface_variant", maxWidth = compact and 250 or 310, maxLines = 1 }),
      ui.label({ text = album, fontSize = 11, color = "on_surface_variant", maxWidth = 310, maxLines = 1, visible = not compact and album ~= "" }),
      ui.progress({ progress = progress, fill = "primary", track = "outline_variant/0.55", radius = 3, width = compact and 250 or 310, height = compact and 4 or 5 }),
      ui.row({ gap = 8, align = "center", justify = "space_between", width = compact and 250 or 310 }, {
        ui.label({ text = duration(position), fontSize = 10, color = "on_surface_variant" }),
        ui.label({ text = duration(length), fontSize = 10, color = "on_surface_variant" }),
      }),
    }
    table.insert(mediaChildren, ui.row({ gap = compact and 10 or 16, align = "center" }, {
      artwork,
      ui.column({ gap = 5, align = "start", flexGrow = 1 }, detailChildren),
      ui.row({ gap = 3, align = "center" }, {
        ui.button({ glyph = "player-skip-back", controlSize = "sm", variant = "ghost", tooltip = "Previous track", onClick = "previousTrack" }),
        ui.button({ glyph = player.status == "Playing" and "player-pause" or "player-play", controlSize = "sm", variant = "primary", tooltip = "Play or pause", onClick = "togglePlayback" }),
        ui.button({ glyph = "player-skip-forward", controlSize = "sm", variant = "ghost", tooltip = "Next track", onClick = "nextTrack" }),
      }),
    }))
  else
    table.insert(mediaChildren, ui.row({ gap = 12, align = "center" }, {
      ui.glyph({ name = "vinyl", size = 22, color = "primary" }),
      ui.column({ gap = 2, align = "start" }, {
        ui.label({ text = "Listening room", fontSize = 15, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = "No player active", fontSize = 11, color = "on_surface_variant" }),
      }),
    }))
  end

  desktopWidget.render(ui.column({
    gap = compact and 8 or 12,
    padding = compact and 14 or 20,
    minWidth = compact and 430 or 560,
    fill = "surface_container/0.82",
    radius = compact and 20 or 26,
    border = "outline_variant/0.45",
    borderWidth = 1,
  }, {
    ui.row({ align = "end", justify = "space_between" }, {
      ui.column({ gap = 1, align = "start" }, {
        ui.label({ text = "Listening", fontSize = 12, fontWeight = "bold", color = "primary" }),
        ui.label({ text = date, fontSize = 12, color = "on_surface_variant" }),
      }),
      ui.label({ text = noctalia.formatTime(timePattern), fontSize = compact and 30 or 42, fontWeight = "bold", color = "on_surface", shadow = false }),
    }),
    ui.separator({ thickness = 1, color = "outline_variant/0.35", spacing = 2 }),
    ui.column({ gap = 6, align = "start" }, mediaChildren),
  }))
end
