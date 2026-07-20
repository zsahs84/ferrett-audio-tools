
-- Ferrett GhostNote Purge v1.0
-- Bulk deletes AI micro notes shorter than 1/32nd
-- Fix for Fadr / UVR AI MIDI
function main()
  local editor = reaper.MIDIEditor_GetActive()
  if not editor then return end
  local take = reaper.MIDIEditor_GetTake(editor)
  if not take then return end
  reaper.Undo_BeginBlock()
  local _, notecnt = reaper.MIDI_CountEvts(take)
  local ppq_per_qn = 960 -- REAPER default, adjust if needed
  local min_len = ppq_per_qn / 8 -- 1/32nd = 0.125 QN = 120 ticks
  -- iterate backwards so deletions do not shift index
  for i = notecnt-1, 0, -1 do
    local _, sel, muted, startppq, endppq, chan, pitch, vel = reaper.MIDI_GetNote(take, i)
    if (endppq - startppq) < min_len then
      reaper.MIDI_DeleteNote(take, i)
    end
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Ferrett: Purge Ghost Notes < 1/32", -1)
end
main()
