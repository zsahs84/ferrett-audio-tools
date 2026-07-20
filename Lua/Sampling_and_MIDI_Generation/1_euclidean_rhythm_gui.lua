--[[
  Euclidean Rhythm Generator - GUI + Audition (REAPER + ReaImGui)
  --------------------------------------------------------------
  Live Euclidean sequencer with a visual step grid AND a PLAY button that
  auditions the pattern in real time (looping) so you can hear it before
  writing it to a MIDI item.

  Audition routes through REAPER's Virtual MIDI Keyboard, so SELECT A TRACK
  WITH AN INSTRUMENT (e.g. ReaSynth) to hear sound.

  Requires: ReaImGui (via ReaPack).
]]

local ctx = reaper.ImGui_CreateContext('Euclidean Rhythm')
local FONT = reaper.ImGui_CreateFont('sans-serif', 14)
reaper.ImGui_Attach(ctx, FONT)

-- State
local pulses, steps, rotation = 5, 16, 0
local note, velocity, accent  = 36, 100, true

local PRESETS = {
  { name="Tresillo E(3,8)",  p=3, s=8 },
  { name="Cinquillo E(5,8)", p=5, s=8 },
  { name="Bossa E(5,16)",    p=5, s=16 },
  { name="Rumba E(7,16)",    p=7, s=16 },
  { name="Four/floor",       p=4, s=16 },
}

local function euclid(p, s, rot)
  local pattern, bucket = {}, 0
  for _ = 1, s do
    bucket = bucket + p
    if bucket >= s then bucket = bucket - s; pattern[#pattern+1] = true
    else pattern[#pattern+1] = false end
  end
  local out = {}
  for i = 1, s do out[i] = pattern[((i-1+rot) % s)+1] end
  return out
end

-- ===== Audition engine (Virtual MIDI Keyboard preview) =====
local au = { playing=false, sched=nil, t0=0, dur=0, fired=0, active={} }

local function au_panic()
  for pitch in pairs(au.active) do reaper.StuffMIDIMessage(0, 0x80, pitch, 0) end
  au.active = {}
end
local function au_stop() au.playing = false; au_panic() end
local function au_start(sched, dur)
  au_panic(); au.sched = sched; au.dur = dur
  au.t0 = reaper.time_precise(); au.fired = 0; au.playing = true
end
local function au_tick()
  if not au.playing or not au.sched then return end
  local now = reaper.time_precise() - au.t0
  if now >= au.dur then
    au_panic(); au.t0 = au.t0 + au.dur; au.fired = 0; now = now - au.dur
  end
  while au.fired < #au.sched and au.sched[au.fired+1].time <= now do
    au.fired = au.fired + 1
    local e = au.sched[au.fired]
    if e.on then reaper.StuffMIDIMessage(0, 0x90, e.pitch, e.vel); au.active[e.pitch] = true
    else reaper.StuffMIDIMessage(0, 0x80, e.pitch, 0); au.active[e.pitch] = nil end
  end
end

local function build_schedule(pattern, bpm)
  local spb = 60 / bpm
  local bar = spb * 4
  local step = bar / steps
  local sched = {}
  for i = 1, steps do
    if pattern[i] then
      local t = (i-1) * step
      local v = (accent and i == 1) and math.min(127, velocity+15) or velocity
      sched[#sched+1] = { time=t,            on=true,  pitch=note, vel=v }
      sched[#sched+1] = { time=t+step*0.9,   on=false, pitch=note }
    end
  end
  table.sort(sched, function(a,b)
    if a.time ~= b.time then return a.time < b.time end
    return (not a.on) and b.on   -- note-offs first at equal time
  end)
  return sched, bar
end

local function project_bpm()
  local _, bpm = reaper.GetProjectTimeSignature2(0)
  return (bpm and bpm > 0) and bpm or 120
end

local function write_to_item(pattern)
  local item = reaper.GetSelectedMediaItem(0, 0)
  if not item then reaper.MB("Select a MIDI item first!", "Euclidean", 0); return end
  local take = reaper.GetActiveTake(item)
  if not take or not reaper.TakeIsMIDI(take) then
    reaper.MB("Selected item is not MIDI.", "Euclidean", 0); return end

  reaper.Undo_BeginBlock()
  local pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
  local len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
  local step_len = len / steps
  for i = 1, steps do
    if pattern[i] then
      local t0 = pos + (i-1) * step_len
      local ppq0 = reaper.MIDI_GetPPQPosFromProjTime(take, t0)
      local ppq1 = reaper.MIDI_GetPPQPosFromProjTime(take, t0 + step_len*0.9)
      local v = (accent and i == 1) and math.min(127, velocity+15) or velocity
      reaper.MIDI_InsertNote(take, false, false, ppq0, ppq1, 0, note, v, true)
    end
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock(("Euclidean E(%d,%d)"):format(pulses, steps), -1)
  reaper.UpdateArrange()
end

local function loop()
  reaper.ImGui_PushFont(ctx, FONT)
  reaper.ImGui_SetNextWindowSize(ctx, 480, 380, reaper.ImGui_Cond_FirstUseEver())
  local visible, open = reaper.ImGui_Begin(ctx, 'Euclidean Rhythm Generator', true)
  if visible then
    reaper.ImGui_Text(ctx, 'Presets:')
    for _, pr in ipairs(PRESETS) do
      reaper.ImGui_SameLine(ctx)
      if reaper.ImGui_SmallButton(ctx, pr.name) then pulses, steps = pr.p, pr.s end
    end
    reaper.ImGui_Separator(ctx)

    local ch
    ch, steps    = reaper.ImGui_SliderInt(ctx, 'Steps', steps, 1, 32)
    ch, pulses   = reaper.ImGui_SliderInt(ctx, 'Pulses (hits)', pulses, 1, steps)
    if pulses > steps then pulses = steps end
    ch, rotation = reaper.ImGui_SliderInt(ctx, 'Rotation', rotation, 0, steps-1)
    ch, note     = reaper.ImGui_SliderInt(ctx, 'MIDI Note', note, 0, 127)
    ch, velocity = reaper.ImGui_SliderInt(ctx, 'Velocity', velocity, 1, 127)
    ch, accent   = reaper.ImGui_Checkbox(ctx, 'Accent first hit', accent)

    reaper.ImGui_Separator(ctx)

    local pattern = euclid(pulses, steps, rotation)

    -- If auditioning, rebuild the loop live so slider tweaks are heard
    if au.playing then
      local sched, bar = build_schedule(pattern, project_bpm())
      au.sched = sched; au.dur = bar
    end

    -- Visual grid, with a moving playhead when auditioning
    local dl = reaper.ImGui_GetWindowDrawList(ctx)
    local px, py = reaper.ImGui_GetCursorScreenPos(ctx)
    local cell = math.min(24, 440 / steps)
    local gap = 3
    local play_step = -1
    if au.playing and au.dur > 0 then
      local phase = ((reaper.time_precise() - au.t0) % au.dur) / au.dur
      play_step = math.floor(phase * steps)
    end
    for i = 1, steps do
      local x = px + (i-1) * (cell + gap)
      local on = pattern[i]
      local col = on and 0x33DD88FF or 0x333333FF
      if on and i == 1 and accent then col = 0xFFCC33FF end
      if (i-1) == play_step then col = on and 0xFFFFFFFF or 0x777777FF end
      reaper.ImGui_DrawList_AddRectFilled(dl, x, py, x+cell, py+cell, col, 4)
    end
    reaper.ImGui_Dummy(ctx, 0, cell + 8)

    local str = {}
    for i = 1, steps do str[i] = pattern[i] and 'x' or '.' end
    reaper.ImGui_Text(ctx, table.concat(str))

    reaper.ImGui_Separator(ctx)

    -- Audition + write buttons
    local play_label = au.playing and 'STOP' or 'PLAY'
    if reaper.ImGui_Button(ctx, play_label, 120, 32) then
      if au.playing then au_stop()
      else
        local sched, bar = build_schedule(pattern, project_bpm())
        au_start(sched, bar)
      end
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'WRITE TO ITEM', 200, 32) then write_to_item(pattern) end

    reaper.ImGui_TextColored(ctx, 0x888888FF,
      'Audition -> select a track with an instrument.')

    au_tick()
    reaper.ImGui_End(ctx)
  end
  reaper.ImGui_PopFont(ctx)
  if open then reaper.defer(loop) else au_panic() end
end

reaper.defer(loop)
reaper.atexit(function() au_panic() end)
