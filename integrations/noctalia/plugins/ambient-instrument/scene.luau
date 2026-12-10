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
  desktopWidget.setWantsSecondTicks(true)
  local showSeconds = noctalia.getConfig("show_seconds") == true
  local showMedia = noctalia.getConfig("show_media") ~= false
  local timePattern = showSeconds and "{:%H:%M:%S}" or "{:%H:%M}"
  local player = showMedia and noctalia.mediaPlayer() or nil
  local date = noctalia.formatTime("%A · %d %B")
  local mediaChildren = {}

  if player ~= nil then
    local title = safe(player.title)
    local artists = artistLine(player)
    local subtitle = artists ~= "" and artists or safe(player.identity)
    local image = mediaImage(player)
    local artwork = image ~= nil and ui.image({ path = image, width = 64, height = 64, radius = 12, fit = "cover" }) or ui.box({ width = 64, height = 64, radius = 12, fill = "primary/0.22" })
    table.insert(mediaChildren, ui.row({ gap = 12, align = "center" }, {
      artwork,
      ui.column({ gap = 2, align = "start", flexGrow = 1 }, {
        ui.label({ text = title ~= "" and title or "Untitled", fontSize = 16, fontWeight = "bold", color = "on_surface", maxWidth = 300 }),
        ui.label({ text = subtitle, fontSize = 12, color = "on_surface_variant", maxWidth = 300 }),
      }),
      ui.row({ gap = 4, align = "center" }, {
        ui.button({ glyph = "player-skip-back", controlSize = "sm", variant = "ghost", tooltip = "Previous track", onClick = "previousTrack" }),
        ui.button({ glyph = player.status == "Playing" and "player-pause" or "player-play", controlSize = "sm", variant = "primary", tooltip = "Play or pause", onClick = "togglePlayback" }),
        ui.button({ glyph = "player-skip-forward", controlSize = "sm", variant = "ghost", tooltip = "Next track", onClick = "nextTrack" }),
      }),
    }))
  else
    table.insert(mediaChildren, ui.row({ gap = 10, align = "center" }, {
      ui.box({ width = 8, height = 8, radius = 4, fill = "secondary" }),
      ui.label({ text = "No music playing", fontSize = 13, color = "on_surface_variant" }),
    }))
  end

  desktopWidget.render(ui.column({
    gap = 10,
    padding = 18,
    minWidth = 420,
    fill = "surface_container/0.82",
    radius = 22,
    border = "outline_variant/0.45",
    borderWidth = 1,
  }, {
    ui.row({ align = "end", justify = "space_between" }, {
      ui.column({ gap = 1, align = "start" }, {
        ui.label({ text = "AFTER HOURS", fontSize = 10, fontWeight = "bold", color = "primary" }),
        ui.label({ text = date, fontSize = 12, color = "on_surface_variant" }),
      }),
      ui.label({ text = noctalia.formatTime(timePattern), fontSize = 38, fontWeight = "bold", color = "on_surface", shadow = true }),
    }),
    ui.separator({ thickness = 1, color = "outline_variant/0.35", spacing = 1 }),
    ui.column({ gap = 6, align = "start" }, mediaChildren),
  }))
end
