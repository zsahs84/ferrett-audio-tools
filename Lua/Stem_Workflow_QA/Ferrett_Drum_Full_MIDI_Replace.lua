
-- Ferrett Drum Full MIDI Replace
-- When Flow drums are messy, timing drifts, or ghost notes too busy
function main()
  reaper.Undo_BeginBlock()
  local item = reaper.GetSelectedMediaItem(0,0)
  if not item then reaper.ShowMessageBox("Select drum audio item to replace","Drum Replace",0) return end
  -- create MIDI track with SSD5
  local midi_tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(midi_tr, "P_NAME", "DRUMS MIDI SSD5", true)
  reaper.TrackFX_AddByName(midi_tr, "SSD5", false, 1)
  reaper.ShowMessageBox("1 Use Dynamic Split to create MIDI C2 placeholders\n2 Run Ghost Purge\n3 Run Drum Humanize Pocket\n4 Map C2->Kick 36, D2->Snare 38, F#1->Hat\nThis replaces messy Flow drums but keeps human pocket","Drum MIDI Replace",0)
  reaper.Undo_EndBlock("Ferrett: Drum MIDI Replace", -1)
end
main()
