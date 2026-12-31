local contract = require("./widget_contract.luau")
local store = require("./local_store.luau")
local function tr(key) return noctalia.tr("local_widgets." .. key) end

local function duration(phase)
  local minutes = phase == "break" and noctalia.getConfig("break_minutes") or noctalia.getConfig("focus_minutes")
  if type(minutes) ~= "number" then minutes = phase == "break" and 5 or 25 end
  return math.clamp(minutes, 1, 120) * 60000
end

local function load()
  local state = store.load("pomodoro.json", {})
  local phase = state.phase == "break" and "break" or "focus"
  local remaining = type(state.remaining_ms) == "number" and math.clamp(state.remaining_ms, 0, duration(phase)) or duration(phase)
  local running = state.running == true and type(state.deadline_ms) == "number"
  if running then remaining = math.max(0, math.min(duration(phase), state.deadline_ms - noctalia.nowMs())) end
  return { phase = phase, running = running and remaining > 0, remaining = remaining,
    deadline = running and state.deadline_ms or nil }
end

local function save(state)
  local record = { version = 1, phase = state.phase, running = state.running,
    remaining_ms = state.remaining }
  if state.running then record.deadline_ms = state.deadline end
  return store.save("pomodoro.json", record)
end

local function startPause()
  local state = load()
  if state.running then
    state.running = false
  else
    if state.remaining <= 0 then state.remaining = duration(state.phase) end
    state.deadline = noctalia.nowMs() + state.remaining
    state.running = true
  end
  save(state)
  update()
end

local function reset()
  local state = { phase = "focus", running = false, remaining = duration("focus") }
  save(state)
  update()
end

local function nextPhase()
  local current = load()
  local phase = current.phase == "focus" and "break" or "focus"
  save({ phase = phase, running = false, remaining = duration(phase) })
  update()
end

function update()
  noctalia.setUpdateInterval(1000)
  local state = load()
  if state.running and state.remaining <= 0 then
    state.running = false
    state.remaining = 0
    save(state)
  end
  contract.setVisible(true)
  local total = duration(state.phase)
  local seconds = math.ceil(state.remaining / 1000)
  local label = string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
  local complete = state.remaining <= 0
  local title = state.phase == "focus" and tr("focus") or tr("break")
  local progress = total > 0 and math.clamp(1 - state.remaining / total, 0, 1) or 0
  desktopWidget.render(ui.column(contract.merge({ gap = 7, align = "stretch" }), {
    ui.row({ gap = 8, align = "center" }, {
      ui.glyph({ name = "hourglass", size = 17, color = "primary" }),
      ui.column({ gap = 1, flexGrow = 1, align = "start" }, {
        ui.label({ text = title, fontSize = 14, color = "on_surface_variant", maxLines = 1 }),
        ui.label({ text = complete and tr("timer_complete") or label, fontSize = 24,
          fontWeight = "bold", color = "on_surface", maxLines = 1 }),
      }),
      ui.button({ glyph = state.running and "player-pause" or "player-play",
        tooltip = state.running and tr("pause") or tr("start"), variant = "secondary", controlSize = "sm",
        onClick = startPause }),
    }),
    ui.progress({ progress = progress, fill = "primary", track = "outline_variant/0.4", radius = 3, height = 4 }),
    ui.row({ gap = 6, align = "center" }, {
      ui.button({ text = tr("reset"), variant = "ghost", controlSize = "sm", onClick = reset }),
      ui.spacer({ flexGrow = 1 }),
      ui.button({ text = tr("next_phase"), variant = "ghost", controlSize = "sm", onClick = nextPhase }),
    }),
  }))
end

update()
