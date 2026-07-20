
-- Owned Tape Echo Slap 110ms - Galaxy + ReaDelay
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","ECHO SLAP 110 OWNED",true)
  reaper.TrackFX_AddByName(tr,"uaudio_galaxy_tape_echo",false,1) -- head1 110ms fb12 wow10 new
  reaper.TrackFX_AddByName(tr,"ReaDelay",false,1) -- safety
  reaper.ShowMessageBox("Slap 110 Owned:\nGalaxy head1 110ms fb12 wow10 new tape\nUse for rap doubles tight","Echo",0)
  reaper.Undo_EndBlock("Echo Slap Owned",-1)
end
main()
