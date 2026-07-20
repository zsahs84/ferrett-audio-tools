
-- Ferrett CC Cleanup v1.1
-- Deletes AI hallucinated Pitch Bend and ModWheel CC1
function main()
  local take = reaper.MIDIEditor_GetTake(reaper.MIDIEditor_GetActive())
  if not take then return end
  reaper.Undo_BeginBlock()
  local _, ccnt = reaper.MIDI_CountEvts(take)
  -- CCs
  for i=ccnt-1, 0, -1 do
    local _, sel, muted, ppq, chanmsg, chan, msg2, msg3 = reaper.MIDI_GetCC(take, i)
    -- 0xB0 = CC, msg2=1 is ModWheel
    if chanmsg == 0xB0 and msg2 == 1 then
      reaper.MIDI_DeleteCC(take, i)
    elseif chanmsg == 0xE0 then -- pitch bend
      reaper.MIDI_DeleteCC(take, i)
    end
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Ferrett: CC Hallucination Cleanup", -1)
end
main()
