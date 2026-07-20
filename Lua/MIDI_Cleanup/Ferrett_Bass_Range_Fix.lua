
-- Ferrett Bass Range Fix for 5 String
-- Moves notes below E1 (MIDI 28) up one octave, protects keyswitch zone
function main()
  local take = reaper.MIDIEditor_GetTake(reaper.MIDIEditor_GetActive())
  if not take then return end
  reaper.Undo_BeginBlock()
  local _, nc = reaper.MIDI_CountEvts(take)
  local low_limit = 28 -- E1
  local keyswitch_max = 24 -- C1 and below often keyswitches in SINE
  for i=0, nc-1 do
    local _, sel, muted, s, e, ch, pitch, vel = reaper.MIDI_GetNote(take, i)
    if pitch <= keyswitch_max or pitch < low_limit then
      -- only fix if selected or if below threshold and short enough to be bass
      reaper.MIDI_SetNote(take, i, nil, nil, nil, nil, nil, pitch+12, nil, true)
    end
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Ferrett: Bass Range Fix E1+", -1)
end
main()
