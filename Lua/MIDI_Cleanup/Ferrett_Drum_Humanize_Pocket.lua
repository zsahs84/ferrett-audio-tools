
-- Ferrett Drum Humanize Pocket v1.0
-- Humanizes but keeps kick and snare tight, ghosts loose
-- Designed for SSD5 after GarageBand Heist
function main()
  local take = reaper.MIDIEditor_GetTake(reaper.MIDIEditor_GetActive())
  if not take then return end
  reaper.Undo_BeginBlock()
  math.randomseed(os.time())
  local _, nc = reaper.MIDI_CountEvts(take)
  for i=0, nc-1 do
    local _, sel, muted, s, e, ch, pitch, vel = reaper.MIDI_GetNote(take, i)
    local len = e - s
    local vel_jitter, time_jitter = 12, 6
    if pitch == 36 then -- kick C1
      vel_jitter, time_jitter = 6, 2
    elseif pitch == 38 or pitch == 40 then -- snare
      vel_jitter, time_jitter = 8, 3
    elseif vel < 40 then -- ghosts
      vel_jitter, time_jitter = 10, 8
    end
    local new_vel = math.max(12, math.min(127, vel + math.random(-vel_jitter, vel_jitter)))
    local new_s = s + math.random(-time_jitter, time_jitter)
    local new_e = new_s + len
    -- push drums 3ms late overall for pocket, bass will be early elsewhere
    if pitch == 36 or pitch == 38 then new_s = new_s + 4; new_e = new_e + 4 end
    reaper.MIDI_SetNote(take, i, nil, nil, new_s, new_e, nil, nil, new_vel, true)
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Ferrett: Drum Humanize Pocket", -1)
end
main()
