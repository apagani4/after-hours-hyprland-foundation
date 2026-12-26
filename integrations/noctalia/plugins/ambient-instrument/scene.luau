-- After Hours original desktop widget.
--
-- This is a music instrument, not a generic status card. The compact state
-- is deliberately quiet for everyday work; the expanded state gives the
-- artwork and record information enough room to become an ambient
-- composition. Both states use the real MPRIS service and remain hidden
-- when there is no player, unless the user opts into an idle state.

local media = require("./media-model.luau")
local contract = require("./widget_contract.luau")

local function tr(key)
  return noctalia.tr("media." .. key)
end

function update()
  local showSeconds = noctalia.getConfig("show_seconds") == true
  local sessionMode = noctalia.getenv("AFTER_HOURS_NOCTALIA_MODE")
  -- The private-alpha everyday preset deliberately gives ownership of media
  -- to the attached Media Ribbon. This is a session policy, not a Settings
  -- override, so user preferences remain intact when the session stops.
  local showMedia = sessionMode ~= "everyday" and noctalia.getConfig("show_media") ~= false
  local hideWhenIdle = noctalia.getConfig("hide_when_idle") == true
  local compact = noctalia.getConfig("compact_mode") == true or contract.density() == "compact"
  -- The material is an authored choice, not a second mandatory card. Keep
  -- the historical default for existing widgets, while allowing Viaduct's
  -- ambient field to place the record sleeve directly on the desktop.
  local background = noctalia.getConfig("background") ~= false
    and noctalia.getConfig("surface") ~= "open"
  local showCover = noctalia.getConfig("show_cover") ~= false
  local showMetadata = noctalia.getConfig("show_metadata") ~= false
  local player = showMedia and noctalia.mediaPlayer() or nil

  -- Position is useful once per second, but an absent player should not keep
  -- a desktop widget hot. MPRIS change events still cause a fresh render.
  noctalia.setUpdateInterval(player and player.status == "Playing" and 1000 or 5000)
  desktopWidget.setWantsSecondTicks(showSeconds and not showMedia)

  if player == nil and not showMedia then
    -- Everyday mode uses this widget as an ambient clock. Media belongs to
    -- the attached Media Ribbon, so the desktop does not repeat the same
    -- track or leave an empty "No music playing" card in the composition.
    local timePattern = showSeconds and "{:%H:%M:%S}" or "{:%H:%M}"
    local date = noctalia.formatTime("%A · %d %B")
    contract.setVisible(true)
    desktopWidget.render(ui.column({ gap = 4, padding = 18, align = "start" }, {
      ui.label({ text = noctalia.formatTime(timePattern), fontSize = 64, fontWeight = "bold", color = "on_surface" }),
      ui.label({ text = date, fontSize = 12, color = "on_surface_variant" }),
    }))
    return
  end

  if player == nil and hideWhenIdle then
    -- Preserve the existing hard hide when the MPRIS provider leaves. The
    -- generic `always` contract means an empty agenda may remain visible, but
    -- a stale last-played title is never an acceptable empty-state surface.
    desktopWidget.setVisible(false)
    return
  end
  contract.setVisible(player ~= nil or not hideWhenIdle)

  if player == nil then
    local date = noctalia.formatTime("%A · %d %B")
    local props = contract.merge({ gap = 12, padding = 12 })
    if not background then props.fill = nil end
    desktopWidget.render(ui.row(props, {
      ui.glyph({ name = "music-off", size = 20, color = "on_surface_variant" }),
      ui.column({ gap = 2, align = "start" }, {
        ui.label({ text = tr("no_music"), fontSize = 13, fontWeight = "bold", color = "on_surface" }),
        ui.label({ text = date, fontSize = 10, color = "on_surface_variant" }),
      }),
    }))
    return
  end

  local title = player.title or ""
  local album = player.album or ""
  local subtitle = media.artist(player)
  local progress, timeLabel = media.progress(player)
  local state = media.statusLabel(player)
  if noctalia.getConfig("grid_card") == true then
    desktopWidget.render(ui.column(contract.merge({ gap = 6, align = "stretch" }), {
      ui.row({ gap = 10, align = "center" }, {
        showCover and media.artwork(player, 42) or ui.glyph({ name = "vinyl", size = 34, color = "primary" }),
        ui.column({ gap = 3, flexGrow = 1, align = "stretch" }, {
          ui.label({ text = title ~= "" and title or tr("untitled_track"),
            fontSize = 14, fontWeight = "medium", color = "on_surface", maxLines = 2, maxWidth = 220 }),
          showMetadata and ui.label({ text = subtitle, fontSize = 12, color = "on_surface_variant",
            maxLines = 1, maxWidth = 220 }) or nil,
        }),
      }),
      progress and ui.progress({ progress = progress, fill = "primary", track = "outline_variant",
        radius = 2, height = 4 }) or ui.box({ height = 4 }),
      ui.row({ gap = 8, align = "center", justify = "space_between" }, {
        ui.label({ text = timeLabel, fontSize = 11, color = "on_surface_variant" }),
        media.controls(player, "sm", "ghost", "outline") or ui.box({ width = 1 }),
      }),
    }))
    return
  end
  local artSize = compact and 74 or 156
  local artwork = showCover and media.artwork(player, artSize)
    or ui.box({ width = artSize, height = artSize, fill = "surface_container_high", radius = 12,
      align = "center", justify = "center" }, {
      ui.glyph({ name = "vinyl", size = math.max(24, artSize * 0.42), color = "primary" }),
    })
  local controls = media.controls(player, compact and "sm" or "md",
    not compact and not background and "secondary" or nil)
  local function line(width)
    if not progress then return ui.box({ height = 4 }) end
    return ui.progress({ progress = progress, fill = "primary", track = "outline_variant/0.55",
      radius = 3, width = width, height = 4 })
  end

  local function metadata(width, gap)
    return { gap = gap, align = "start", minWidth = width, flexGrow = 1,
      padding = background and 0 or 10, radius = 10,
      fill = not background and "surface_container/0.88" or nil }
  end
  local ink = "on_surface"
  local secondaryInk = "on_surface_variant"
  local accentInk = "primary"

  if compact then
    -- Compact is a single horizontal instrument: the cover is the only
    -- framed image and the controls share the same visual baseline.
    local props = contract.merge({ gap = 14, padding = 12 })
    if not background then props.fill = nil end
    desktopWidget.render(ui.row(props, {
      artwork,
      ui.column(metadata(300, 4), {
        ui.row({ gap = 7, align = "center", justify = "space_between" }, {
          ui.label({ text = state, fontSize = 10, fontWeight = "bold", color = accentInk }),
          ui.label({ text = timeLabel, fontSize = 10, color = secondaryInk }),
        }),
        ui.label({ text = title ~= "" and title or tr("untitled_track"), fontSize = 15,
          fontWeight = "bold", color = ink, maxWidth = 430, maxLines = 2 }),
        showMetadata and ui.label({ text = subtitle, fontSize = 12, color = secondaryInk,
          maxWidth = 430, maxLines = 1 }) or nil,
        line(300),
      }),
      controls or ui.box({ width = 1 }),
    }))
    return
  end

  -- Expanded mode is deliberately not a larger copy of compact mode: the
  -- cover is a primary plane, while the record information is editorial and
  -- the controls sit on the same baseline as the progress marker.
  local props = contract.merge({ gap = 20, padding = 18 })
  if not background then props.fill = nil end
  local detailsProps = metadata(500, 9)
  desktopWidget.render(ui.row(props, {
    artwork,
    ui.column(detailsProps, {
      ui.label({ text = state, fontSize = 12, fontWeight = "bold", color = accentInk }),
      ui.label({ text = title ~= "" and title or tr("untitled_track"), fontSize = 24,
        fontWeight = "bold", color = ink, maxWidth = 640, maxLines = 2 }),
      showMetadata and ui.label({ text = subtitle, fontSize = 14, color = secondaryInk,
        maxWidth = 640, maxLines = 1 }) or nil,
      showMetadata and ui.label({ text = album, fontSize = 12, color = accentInk,
        maxWidth = 640, maxLines = 1, visible = album ~= "" }) or nil,
      line(500),
      ui.row({ gap = 10, align = "center", justify = "space_between", width = 500 }, {
        ui.label({ text = timeLabel, fontSize = 12, color = secondaryInk }),
        controls or ui.box({ width = 1 }),
      }),
    }),
  }))
end
