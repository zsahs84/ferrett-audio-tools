
-- Ferrett Drum Vinyl Crunch - Basement dead kit
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","DRUMS VINYL CRUNCH",true)
  reaper.TrackFX_AddByName(tr,"ReaSamplOmatic5000",false,1)
  reaper.TrackFX_AddByName(tr,"Tape Cassette 2",false,1)
  reaper.TrackFX_AddByName(tr,"IVGI2",false,1)
  reaper.TrackFX_AddByName(tr,"kHs Transient Shaper",false,1)
  reaper.TrackFX_AddByName(tr,"ValhallaSupermassive",false,1)
  reaper.ShowMessageBox("Vinyl Crunch:\nReaSamplOmatic kit, Cassette Worn 30%, IVGI2 30%, Transient -20% sustain for dead basement, Supermassive tiny room 5% for glue","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Vinyl Crunch Drums",-1)
end
main()
