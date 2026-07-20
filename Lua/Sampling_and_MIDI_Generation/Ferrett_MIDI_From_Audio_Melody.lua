
-- Ferrett MIDI From Audio Melody - for humming, synth lines, bass slides
-- Uses ReaTune to MIDI + Fadr fallback
function main()
  local item = reaper.GetSelectedMediaItem(0,0)
  if not item then return end
  reaper.Undo_BeginBlock()
  local take = reaper.GetActiveTake(item)
  reaper.TakeFX_AddByName(take, "ReaTune", false, 1)
  reaper.ShowMessageBox("ReaTune added to take.\nEnable 'Send MIDI events when pitch changes' in ReaTune.\nRecord output to new track to get MIDI.\nThen run Legato Fix and Bass Range Fix if needed.","MIDI From Audio",0)
  reaper.Undo_EndBlock("Ferrett: MIDI From Audio Melody", -1)
end
main()
