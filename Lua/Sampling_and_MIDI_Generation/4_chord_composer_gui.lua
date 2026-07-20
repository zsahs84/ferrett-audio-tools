--[[
  Chord Progression Composer - GUI + Audition (REAPER + ReaImGui)
  --------------------------------------------------------------
  Functional-harmony chord generator with voice leading. Pick key/mode,
  ROLL a progression, PLAY it back as block chords (looping) to audition,
  then WRITE to a MIDI item.

  Audition routes through the Virtual MIDI Keyboard, so SELECT A TRACK WITH
  AN INSTRUMENT to hear it.

  Requires: ReaImGui (via ReaPack).
]]

math.randomseed(os.time())
local ctx = reaper.ImGui_CreateContext('Chord Composer')
local FONT = reaper.ImGui_CreateFont('sans-serif', 14)
reaper.ImGui_Attach(ctx, FONT)

local NOTE_NAMES = { "C","C#","D","D#","E","F","F#","G","G#","A","A#","B" }
local MODES = { major={0,2,4,5,7,9,11}, minor={0,2,3,5,7,8,10} }
local QUALITIES = {
  major = {{0,4,7},{0,3,7},{0,3,7},{0,4,7},{0,4,7},{0,3,7},{0,3,6}},
  minor = {{0,3,7},{0,3,6},{0,4,7},{0,3,7},{0,3,7},{0,4,7},{0,4,7}},
}
local FLOW = { [1]={2,3,4,5,6}, [2]={5,7}, [3]={4,6}, [4]={1,2,5,7}, [5]={1,6}, [6]={2,4,5}, [7]={1} }
local ROMAN = {"I","II","III","IV","V","VI","VII"}

-- State
local key, mode_idx = 0, 0
local chord_count, seventh_pct = 4, 30
local progression = nil

local function project_bpm()
  local _, bpm = reaper.GetProjectTimeSignature2(0)
  return (bpm and bpm > 0) and bpm or 120
end

local function build_chord(key_root, mode, degree, add7)
  local scale = MODES[mode]
  local root = key_root + scale[degree]
  local chord = {}
  for _, iv in ipairs(QUALITIES[mode][degree]) do chord[#chord+1] = root + iv end
  if add7 then chord[#chord+1] = root + 10 end
  return chord
end

local function voice_lead(chord, prev)
  if not prev then return chord end
  local voiced = {}
  for _, n in ipairs(chord) do
    local best, bd = n, math.huge
    for oct = -2, 2 do
      local c = n + oct*12
      local d = math.huge
      for _, p in ipairs(prev) do d = math.min(d, math.abs(c-p)) end
      if c >= 48 and c <= 76 and d < bd then best, bd = c, d end
    end
    voiced[#voiced+1] = best
  end
  return voiced
end

local function roll()
  local degrees = { 1 }
  for i = 2, chord_count-1 do
    local opts = FLOW[degrees[i-1]]; degrees[i] = opts[math.random(#opts)]
  end
  if chord_count > 2 then degrees[chord_count] = 1 end
  progression = {}
  for i, d in ipairs(degrees) do
    progression[i] = { degree=d, add7=(math.random(100) <= seventh_pct) }
  end
end

-- Return voiced chords (list of pitch-lists) for the current progression
local function voiced_chords()
  if not progression then return nil end
  local mode = (mode_idx == 1) and "minor" or "major"
  local key_root = 60 + key
  local out, prev = {}, nil
  for _, c in ipairs(progression) do
    local chord = voice_lead(build_chord(key_root, mode, c.degree, c.add7), prev)
    prev = chord; out[#out+1] = chord
  end
  return out
end

-- ===== Audition engine =====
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
  if now >= au.dur then au_panic(); au.t0 = au.t0 + au.dur; au.fired = 0; now = now - au.dur end
  while au.fired < #au.sched and au.sched[au.fired+1].time <= now do
    au.fired = au.fired + 1
    local e = au.sched[au.fired]
    if e.on then reaper.StuffMIDIMessage(0, 0x90, e.pitch, e.vel); au.active[e.pitch] = true
    else reaper.StuffMIDIMessage(0, 0x80, e.pitch, 0); au.active[e.pitch] = nil end
  end
end

local function build_schedule(chords, bpm)
  local spb = 60 / bpm
  local chord_dur = spb * 2   -- 2 beats per chord for audition
  local sched, t = {}, 0
  for _, chord in ipairs(chords) do
    for _, p in ipairs(chord) do
      sched[#sched+1] = { time=t,                on=true,  pitch=p, vel=90 }
      sched[#sched+1] = { time=t+chord_dur*0.95, on=false, pitch=p }
    end
    t = t + chord_dur
  end
  table.sort(sched, function(a,b)
    if a.time ~= b.time then return a.time < b.time end
    return (not a.on) and b.on
  end)
  return sched, t
end

local function write()
  if not progression then roll() end
  local chords = voiced_chords()
  local item = reaper.GetSelectedMediaItem(0, 0)
  local take = item and reaper.GetActiveTake(item)
  if not take or not reaper.TakeIsMIDI(take) then
    local track = reaper.GetSelectedTrack(0, 0)
    if not track then
      reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
      track = reaper.GetTrack(0, reaper.CountTracks(0)-1)
      reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "Chords", true)
    end
    local cursor = reaper.GetCursorPosition()
    local bar = 240 / project_bpm()
    item = reaper.CreateNewMIDIItemInProj(track, cursor, cursor + bar*#chords)
    take = reaper.GetActiveTake(item)
  end

  reaper.Undo_BeginBlock()
  local pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
  local len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
  local clen = len / #chords
  for i, chord in ipairs(chords) do
    local t0 = pos + (i-1)*clen
    local ppq0 = reaper.MIDI_GetPPQPosFromProjTime(take, t0)
    local ppq1 = reaper.MIDI_GetPPQPosFromProjTime(take, t0 + clen*0.98)
    for _, p in ipairs(chord) do
      reaper.MIDI_InsertNote(take, false, false, ppq0, ppq1, 0, p, 90, true)
    end
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Write chord progression", -1)
  reaper.UpdateArrange()
end

local function progression_string()
  if not progression then return "(roll one)" end
  local t = {}
  for _, c in ipairs(progression) do t[#t+1] = ROMAN[c.degree] .. (c.add7 and "7" or "") end
  return table.concat(t, "  -  ")
end

local function loop()
  reaper.ImGui_PushFont(ctx, FONT)
  reaper.ImGui_SetNextWindowSize(ctx, 440, 350, reaper.ImGui_Cond_FirstUseEver())
  local visible, open = reaper.ImGui_Begin(ctx, 'Chord Progression Composer', true)
  if visible then
    if reaper.ImGui_BeginCombo(ctx, 'Key', NOTE_NAMES[key+1]) then
      for i = 0, 11 do
        if reaper.ImGui_Selectable(ctx, NOTE_NAMES[i+1], key == i) then key = i end
      end
      reaper.ImGui_EndCombo(ctx)
    end
    local mode_label = (mode_idx == 1) and "minor" or "major"
    if reaper.ImGui_BeginCombo(ctx, 'Mode', mode_label) then
      if reaper.ImGui_Selectable(ctx, 'major', mode_idx==0) then mode_idx = 0 end
      if reaper.ImGui_Selectable(ctx, 'minor', mode_idx==1) then mode_idx = 1 end
      reaper.ImGui_EndCombo(ctx)
    end

    local ch
    ch, chord_count = reaper.ImGui_SliderInt(ctx, 'Chords', chord_count, 2, 8)
    ch, seventh_pct = reaper.ImGui_SliderInt(ctx, '7th chord %', seventh_pct, 0, 100)

    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, 'ROLL', 90, 30) then
      roll()
      if au.playing then
        local sched, dur = build_schedule(voiced_chords(), project_bpm())
        au_start(sched, dur)
      end
    end
    reaper.ImGui_SameLine(ctx)
    local play_label = au.playing and 'STOP' or 'PLAY'
    if reaper.ImGui_Button(ctx, play_label, 90, 30) then
      if au.playing then au_stop()
      else
        if not progression then roll() end
        local sched, dur = build_schedule(voiced_chords(), project_bpm())
        au_start(sched, dur)
      end
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'WRITE TO ITEM', 160, 30) then write() end

    reaper.ImGui_Separator(ctx)
    reaper.ImGui_Text(ctx, ('%s %s'):format(NOTE_NAMES[key+1], mode_label))
    reaper.ImGui_TextColored(ctx, 0x88FFAAFF, progression_string())
    reaper.ImGui_TextColored(ctx, 0x888888FF, 'Audition -> select a track with an instrument.')

    au_tick()
    reaper.ImGui_End(ctx)
  end
  reaper.ImGui_PopFont(ctx)
  if open then reaper.defer(loop) else au_panic() end
end

reaper.defer(loop)
reaper.atexit(function() au_panic() end)
