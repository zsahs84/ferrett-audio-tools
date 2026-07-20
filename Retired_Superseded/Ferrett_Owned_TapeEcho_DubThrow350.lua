
-- Owned Dub Throw 350ms - Galaxy + ReaDelay feedback safety
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","ECHO DUB THROW 350 OWNED",true)
  reaper.TrackFX_AddByName(tr,"uaudio_galaxy_tape_echo",false,1) -- head2+3 350ms fb35 wow25 worn
  reaper.TrackFX_AddByName(tr,"kHs Delay",false,1) -- extra
  reaper.ShowMessageBox("Dub Throw 350 Owned:\nGalaxy 350ms fb35 wow25 worn\nAutomate send +6dB last word, fb to 85% 500ms then 20% to avoid blowup","Echo",0)
  reaper.Undo_EndBlock("Echo Dub Owned",-1)
end
main()
