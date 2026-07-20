
-- Ferrett Drum Bus Builder - Basement Kit
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "DRUM BUS - BASEMENT", true)
  reaper.TrackFX_AddByName(tr, "kHs Transient Shaper", false, 1)
  reaper.TrackFX_AddByName(tr, "CHOWTapeModel", false, 1)
  reaper.TrackFX_AddByName(tr, "TDR Kotelnikov", false, 1)
  reaper.TrackFX_AddByName(tr, "Drawmer S73", false, 1)
  reaper.ShowMessageBox("Drum Bus: Transient +15% attack, CHOW 7.5ips, Kotelnikov 1.5dB glue, S73 for snap","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Build Drum Bus", -1)
end
main()
