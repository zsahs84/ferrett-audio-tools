
-- Owned Trash Stage2 Warm Cassette - Tape Cassette 2
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","TRASH STAGE2 CASSETTE OWNED",true)
  reaper.TrackFX_AddByName(tr,"Tape Cassette 2",false,1) -- Worn preset wow20 flutter15 7.5ips +5dB
  reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1) -- add wow flutter extra
  reaper.ShowMessageBox("Stage2 Warm Cassette Owned:\nTape Cassette2 Worn wow20 flutter15 7.5ips +5dB\nCHOW add 10% wow for basement warble","Trash",0)
  reaper.Undo_EndBlock("Trash Stage2 Owned",-1)
end
main()
