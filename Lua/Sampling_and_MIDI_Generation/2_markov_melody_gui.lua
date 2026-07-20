--[[
  Markov Melody Machine - GUI + Audition (REAPER + ReaImGui)
  ---------------------------------------------------------
  Learn note transitions from a source item, GENERATE a new melody, then
  PLAY it back (looping) to audition before it lives in your project.

  Audition routes through the Virtual MIDI Keyboard, so SELECT A TRACK WITH
  AN INSTRUMENT to hear it.

  Requires: ReaImGui (via ReaPack).
]]

math.randomseed(os.time())
local ctx = reaper.ImGui_CreateContext('Markov Melody')
local FONT = reaper.ImGui_CreateFont('sans-serif', 14)
reaper.ImGui_Attach(ctx, FONT)

-- State
local gen_count, order, temperature = 16, 1, 0.7
local status = "No source learned yet."
local model1, model2, all_notes = nil, nil, nil
local last_gen = nil  -- generated notes for audition {pitch,vel,len_ppq}

local function project_bpm()
  local _, bpm = reaper.GetProjectTimeSignature2(0)
  return (bpm and bpm > 0) and bpm or 120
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

local function build_schedule(notes, bpm)
  local spb = 60 / bpm
  local sched, t = {}, 0
  for _, n in ipairs(notes) do
    local dur = (n.len / 960) * spb
    sched[#sched+1] = { time=t,            on=true,  pitch=n.pitch, vel=n.vel }
    sched[#sched+1] = { time=t+dur*0.92,   on=false, pitch=n.pitch }
    t = t + dur
  end
  table.sort(sched, function(a,b)
    if a.time ~= b.time then return a.time < b.time end
    return (not a.on) and b.on
  end)
  return sched, t
end

local function learn()
  local item = reaper.GetSelectedMediaItem(0, 0)
  if not item then status = "Select a source MIDI item!"; return end
  local take = reaper.GetActiveTake(item)
  if not take or not reaper.TakeIsMIDI(take) then status = "Not a MIDI item."; return end
  local _, nc = reaper.MIDI_CountEvts(take)
  if nc < 3 then status = "Need at least 3 notes."; return end

  local notes = {}
  for i = 0, nc-1 do
    local _,_,_,sp,ep,_,pitch,vel = reaper.MIDI_GetNote(take, i)
    notes[#notes+1] = { pitch=pitch, vel=vel, len=ep-sp, start=sp }
  end
  table.sort(notes, function(a,b) return a.start < b.start end)
  all_notes = notes
  model1 = {}
  for i = 1, #notes-1 do
    local f = notes[i].pitch
    model1[f] = model1[f] or {}; table.insert(model1[f], notes[i+1])
  end
  model2 = {}
  for i = 1, #notes-2 do
    local k = notes[i].pitch .. "," .. notes[i+1].pitch
    model2[k] = model2[k] or {}; table.insert(model2[k], notes[i+2])
  end
  status = ("Learned %d notes. Ready to generate."):format(#notes)
end

local function weighted_pick(options)
  if not options or #options == 0 then return all_notes[math.random(#all_notes)] end
  local freq = {}
  for _, n in ipairs(options) do
    freq[n.pitch] = freq[n.pitch] or { count=0, note=n }
    freq[n.pitch].count = freq[n.pitch].count + 1
  end
  local list = {}
  for _, v in pairs(freq) do list[#list+1] = v end
  local total = 0
  for _, v in ipairs(list) do
    v.weight = v.count ^ (1 / math.max(0.05, temperature)); total = total + v.weight
  end
  local r = math.random() * total
  for _, v in ipairs(list) do r = r - v.weight; if r <= 0 then return v.note end end
  return list[#list].note
end

local function generate_notes()
  if not model1 then return nil end
  local out = {}
  local prev1 = all_notes[math.random(#all_notes)]
  local prev2 = nil
  for _ = 1, gen_count do
    out[#out+1] = { pitch=prev1.pitch, vel=prev1.vel, len=math.max(120, prev1.len) }
    local nxt
    if order == 2 and prev2 then nxt = weighted_pick(model2[prev2.pitch..","..prev1.pitch])
    else nxt = weighted_pick(model1[prev1.pitch]) end
    prev2, prev1 = prev1, nxt
  end
  return out
end

local function generate_and_write()
  local notes = generate_notes()
  if not notes then status = "Learn a source first!"; return end
  last_gen = notes
  local track = reaper.GetSelectedTrack(0, 0)
    or (reaper.GetSelectedMediaItem(0,0) and reaper.GetMediaItem_Track(reaper.GetSelectedMediaItem(0,0)))
  if not track then status = "Select a track."; return end

  reaper.Undo_BeginBlock()
  local cursor = reaper.GetCursorPosition()
  local item = reaper.CreateNewMIDIItemInProj(track, cursor, cursor + gen_count*0.5)
  local take = reaper.GetActiveTake(item)
  local ppq = 0
  for _, n in ipairs(notes) do
    reaper.MIDI_InsertNote(take, false, false, ppq, ppq+n.len, 0, n.pitch, n.vel, true)
    ppq = ppq + n.len
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Generate Markov melody", -1)
  reaper.UpdateArrange()
  status = ("Generated %d notes (order %d)."):format(gen_count, order)
end

local function loop()
  reaper.ImGui_PushFont(ctx, FONT)
  reaper.ImGui_SetNextWindowSize(ctx, 430, 340, reaper.ImGui_Cond_FirstUseEver())
  local visible, open = reaper.ImGui_Begin(ctx, 'Markov Melody Machine', true)
  if visible then
    if reaper.ImGui_Button(ctx, 'LEARN from selected item', 240, 28) then learn() end
    reaper.ImGui_Separator(ctx)

    local ch
    ch, gen_count   = reaper.ImGui_SliderInt(ctx, 'Notes to generate', gen_count, 2, 64)
    ch, order       = reaper.ImGui_SliderInt(ctx, 'Markov order', order, 1, 2)
    ch, temperature = reaper.ImGui_SliderDouble(ctx, 'Temperature', temperature, 0.05, 1.5, '%.2f')
    reaper.ImGui_TextWrapped(ctx, order == 1
      and 'Order 1: loose, wandering melodies.'
      or  'Order 2: tighter, more musically coherent.')

    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, 'GENERATE + WRITE', 180, 30) then
      generate_and_write()
      if last_gen then
        local sched, dur = build_schedule(last_gen, project_bpm())
        if au.playing then au_start(sched, dur) end  -- refresh live loop
      end
    end
    reaper.ImGui_SameLine(ctx)

    -- Audition the last generated melody
    local play_label = au.playing and 'STOP' or 'PLAY'
    if reaper.ImGui_Button(ctx, play_label, 100, 30) then
      if au.playing then au_stop()
      else
        local notes = last_gen or generate_notes()
        if notes then
          last_gen = notes
          local sched, dur = build_schedule(notes, project_bpm())
          au_start(sched, dur)
        else status = "Learn a source first!" end
      end
    end

    reaper.ImGui_Separator(ctx)
    reaper.ImGui_TextColored(ctx, 0x66CCFFFF, status)
    reaper.ImGui_TextColored(ctx, 0x888888FF, 'Audition -> select a track with an instrument.')

    au_tick()
    reaper.ImGui_End(ctx)
  end
  reaper.ImGui_PopFont(ctx)
  if open then reaper.defer(loop) else au_panic() end
end

reaper.defer(loop)
reaper.atexit(function() au_panic() end)
