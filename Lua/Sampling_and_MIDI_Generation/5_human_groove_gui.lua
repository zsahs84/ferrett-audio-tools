--[[
  Human Groove Engine - GUI + Audition (REAPER + ReaImGui)
  -------------------------------------------------------
  Humanizer with live sliders. LOAD snapshots the original note positions,
  so every APPLY re-feels from the clean original (no compounding). The
  PLAY button auditions the CURRENT feel settings (looping) BEFORE you
  commit them with APPLY.

  Audition routes through the Virtual MIDI Keyboard, so SELECT A TRACK WITH
  AN INSTRUMENT to hear it.

  Requires: ReaImGui (via ReaPack).
]]

math.randomseed(os.time())
local ctx = reaper.ImGui_CreateContext('Human Groove')
local FONT = reaper.ImGui_CreateFont('sans-serif', 14)
reaper.ImGui_Attach(ctx, FONT)

-- State
local swing, jitter, drift, velfeel = 55, 6, 12, 40
local status = "Select a MIDI item and press LOAD."
local original = nil
local loaded_take = nil

local function project_bpm()
  local _, bpm = reaper.GetProjectTimeSignature2(0)
  return (bpm and bpm > 0) and bpm or 120
end

local function gaussian()
  local u1, u2 = math.random(), math.random()
  return math.sqrt(-2*math.log(u1)) * math.cos(2*math.pi*u2)
end

-- Compute grooved (start_ppq, vel) for each original note given current sliders
local function compute_groove()
  if not original then return nil end
  local ppb = 960
  local sixteenth = ppb / 4
  local sw = swing / 100
  local out, seen = {}, {}
  local min_s, max_s = math.huge, -math.huge
  for _, n in ipairs(original) do
    min_s = math.min(min_s, n.start); max_s = math.max(max_s, n.start)
  end
  local span = math.max(1, max_s - min_s)

  for _, n in ipairs(original) do
    local s = n.start
    local nearest16 = math.floor((s / sixteenth) + 0.5)
    local offbeat = (nearest16 % 2) == 1
    local downbeat = (s % ppb) < (sixteenth / 2)
    if offbeat and sw > 0.5 then s = s + (sw - 0.5)*2*(sixteenth*0.66) end
    local phase = (n.start - min_s) / span
    s = s + math.sin(phase * math.pi * 2) * drift * 2
    s = s + gaussian() * jitter * 1.0
    local v = n.vel
    local vf = velfeel / 100
    if downbeat then v = v + 12*vf elseif offbeat then v = v - 18*vf end
    v = math.floor(math.max(1, math.min(127, v + gaussian()*8*vf)))
    local key = math.floor(s)
    seen[key] = (seen[key] or 0) + 1
    if seen[key] > 1 then s = s + (seen[key]-1)*3 end
    s = math.max(0, s)
    out[#out+1] = { start=s, len=n.len, pitch=n.pitch, vel=v }
  end
  table.sort(out, function(a,b) return a.start < b.start end)
  return out
end

local function load_item()
  local item = reaper.GetSelectedMediaItem(0, 0)
  if not item then status = "No item selected."; return end
  local take = reaper.GetActiveTake(item)
  if not take or not reaper.TakeIsMIDI(take) then status = "Not MIDI."; return end
  local _, nc = reaper.MIDI_CountEvts(take)
  original = {}
  for i = 0, nc-1 do
    local _, sel, muted, sp, ep, chan, pitch, vel = reaper.MIDI_GetNote(take, i)
    original[#original+1] = { start=sp, len=ep-sp, vel=vel, pitch=pitch, chan=chan, sel=sel, muted=muted }
  end
  loaded_take = take
  status = ("Loaded %d notes. Move sliders, PLAY to preview, APPLY to bake."):format(nc)
end

local function apply()
  if not original or not loaded_take then status = "Load an item first."; return end
  reaper.Undo_BeginBlock()
  reaper.MIDI_DisableSort(loaded_take)
  -- Recompute unsorted so note index aligns with the take's note indices
  local ppb = 960; local sixteenth = ppb/4; local sw = swing/100
  local seen = {}
  local min_s, max_s = math.huge, -math.huge
  for _, n in ipairs(original) do min_s=math.min(min_s,n.start); max_s=math.max(max_s,n.start) end
  local span = math.max(1, max_s-min_s)
  for i = 0, #original-1 do
    local n = original[i+1]
    local s = n.start
    local nearest16 = math.floor((s/sixteenth)+0.5)
    local offbeat = (nearest16 % 2) == 1
    local downbeat = (s % ppb) < (sixteenth/2)
    if offbeat and sw > 0.5 then s = s + (sw-0.5)*2*(sixteenth*0.66) end
    local phase = (n.start-min_s)/span
    s = s + math.sin(phase*math.pi*2)*drift*2 + gaussian()*jitter*1.0
    local v = n.vel; local vf = velfeel/100
    if downbeat then v = v+12*vf elseif offbeat then v = v-18*vf end
    v = math.floor(math.max(1, math.min(127, v + gaussian()*8*vf)))
    local key = math.floor(s); seen[key] = (seen[key] or 0)+1
    if seen[key] > 1 then s = s + (seen[key]-1)*3 end
    s = math.max(0, s)
    reaper.MIDI_SetNote(loaded_take, i, n.sel, n.muted,
      math.floor(s), math.floor(s+n.len), n.chan, n.pitch, v, true)
  end
  reaper.MIDI_Sort(loaded_take)
  reaper.Undo_EndBlock("Human Groove apply", -1)
  reaper.UpdateArrange()
  status = "Applied. Move sliders + APPLY again to re-feel from original."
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

local function build_schedule(groove, bpm)
  local spb = 60 / bpm
  local sched = {}
  local last_end = 0
  for _, n in ipairs(groove) do
    local t   = (n.start / 960) * spb
    local dur = (n.len   / 960) * spb
    sched[#sched+1] = { time=t,               on=true,  pitch=n.pitch, vel=n.vel }
    sched[#sched+1] = { time=t+dur*0.92,       on=false, pitch=n.pitch }
    last_end = math.max(last_end, t + dur)
  end
  table.sort(sched, function(a,b)
    if a.time ~= b.time then return a.time < b.time end
    return (not a.on) and b.on
  end)
  return sched, last_end + spb*0.25
end

local function loop()
  reaper.ImGui_PushFont(ctx, FONT)
  reaper.ImGui_SetNextWindowSize(ctx, 420, 320, reaper.ImGui_Cond_FirstUseEver())
  local visible, open = reaper.ImGui_Begin(ctx, 'Human Groove Engine', true)
  if visible then
    if reaper.ImGui_Button(ctx, 'LOAD selected item', 200, 28) then load_item() end
    reaper.ImGui_Separator(ctx)

    local ch
    ch, swing   = reaper.ImGui_SliderInt(ctx, 'Swing %', swing, 0, 100)
    ch, jitter  = reaper.ImGui_SliderInt(ctx, 'Timing jitter (ms)', jitter, 0, 30)
    ch, drift   = reaper.ImGui_SliderInt(ctx, 'Drift depth (ms)', drift, 0, 40)
    ch, velfeel = reaper.ImGui_SliderInt(ctx, 'Velocity feel %', velfeel, 0, 100)

    reaper.ImGui_Separator(ctx)
    local play_label = au.playing and 'STOP' or 'PLAY (preview feel)'
    if reaper.ImGui_Button(ctx, play_label, 170, 32) then
      if au.playing then au_stop()
      else
        local groove = compute_groove()
        if groove then
          local sched, dur = build_schedule(groove, project_bpm())
          au_start(sched, dur)
        else status = "Load an item first!" end
      end
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'APPLY', 90, 32) then apply() end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'Reset', 70, 32) then
      swing, jitter, drift, velfeel = 55, 6, 12, 40
    end

    -- Live-refresh the audition loop as sliders move
    if au.playing then
      local groove = compute_groove()
      if groove then
        local sched, dur = build_schedule(groove, project_bpm())
        au.sched = sched; au.dur = dur
      end
    end

    reaper.ImGui_Separator(ctx)
    reaper.ImGui_TextWrapped(ctx, status)
    reaper.ImGui_TextColored(ctx, 0x888888FF, 'Audition -> select a track with an instrument.')

    au_tick()
    reaper.ImGui_End(ctx)
  end
  reaper.ImGui_PopFont(ctx)
  if open then reaper.defer(loop) else au_panic() end
end

reaper.defer(loop)
reaper.atexit(function() au_panic() end)
