local media = require("./media-model.luau")
local visible = false
local last

local function tr(key)
  return noctalia.tr("media." .. key)
end

local function label(text, size, color, limit, weight, lines)
  return ui.label({ text = text, fontSize = size, color = color, maxWidth = limit,
    fontWeight = weight or "normal", maxLines = lines or 1 })
end

local function close()
  return ui.button({ glyph = "close", tooltip = tr("close_controls"), controlSize = "sm", variant = "ghost",
    onClick = function() panel.close() end })
end

local function render(player, progress, duration)
  if not player then
    panel.render(ui.row({ gap = 12, padding = 10, align = "center" }, {
      ui.glyph({ name = "music-off", size = 22, color = "on_surface_variant" }),
      label(tr("no_player"), 15),
      ui.spacer({ flexGrow = 1 }),
      close(),
    }))
    return
  end
  local subtitle = media.artist(player)
  local status = media.statusLabel(player)
  local title = player.title and player.title ~= "" and player.title or tr("untitled_track")
  local row = {
    label(status, 12, "primary"),
    ui.spacer({ flexGrow = 1 }),
    label(duration, 12, "on_surface_variant"),
  }
  local transport = media.controls(player, "md")
  local details = {
    ui.row({ gap = 8, align = "center" }, { label(title, 23, "on_surface", 525, "bold", 2),
      ui.spacer({ flexGrow = 1 }), close() }),
    label(subtitle, 14, "on_surface_variant", 620),
  }
  if player.album and player.album ~= "" then table.insert(details, label(player.album, 12, "on_surface_variant", 620)) end
  if progress then
    table.insert(details, ui.progress({ progress = progress, fill = "primary", track = "outline_variant",
      radius = 2, height = 4, width = 300 }))
  end
  table.insert(details, ui.row({ gap = 14, align = "center" }, row))
  if transport then table.insert(details, transport) end
  panel.render(ui.row({ gap = 17, padding = 14, align = "center" }, {
    media.artwork(player, 112),
    ui.column({ gap = 7, flexGrow = 1, align = "stretch" }, details),
  }))
end

function update()
  if not visible then return end
  local player = noctalia.mediaPlayer()
  local progress, duration
  if player then progress, duration = media.progress(player) end
  local signature = player and noctalia.json.encode({ player.busName, player.trackId, player.status,
    player.title, player.artUrl, media.artist(player), player.album, duration, player.canControl,
    player.canGoNext, player.canGoPrevious, player.canPlay, player.canPause }) or ""
  if signature ~= last then last = signature; render(player, progress, duration) end
end

function onOpen()
  visible, last = true, nil
  panel.setWantsSecondTicks(true)
  update()
end

function onClose()
  visible, last = false, nil
  panel.setWantsSecondTicks(false)
end

function onConfigChanged()
  last = nil
  update()
end
