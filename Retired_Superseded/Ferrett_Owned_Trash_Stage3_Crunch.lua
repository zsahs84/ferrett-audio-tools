
-- Owned Trash Stage3 Crunch - kHs Distortion + Sat + 610-A + 1176
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","TRASH STAGE3 CRUNCH OWNED",true)
  reaper.TrackFX_AddByName(tr,"kHs Distortion",false,1) -- drive35% replaces Raw
  reaper.TrackFX_AddByName(tr,"Saturation Knob",false,1) -- 40%
  reaper.TrackFX_AddByName(tr,"uaudio_610_a",false,1) -- input +8dB
  reaper.TrackFX_AddByName(tr,"uaudio_ua_1176",false,1) -- all buttons 12dB
  reaper.ShowMessageBox("Stage3 Crunch Owned:\nkHs Distortion 35% tone60%\nSat Knob 40%\n610-A +8dB\n1176 all buttons 12dB GR","Trash",0)
  reaper.Undo_EndBlock("Trash Stage3 Owned",-1)
end
main()
