
-- Owned Trash Stage4 LoFi Radio - Nova bandpass + kHs + IVGI2
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","TRASH STAGE4 LOFI RADIO OWNED",true)
  reaper.TrackFX_AddByName(tr,"TDR Nova",false,1) -- HPF300 LPF3.2k
  reaper.TrackFX_AddByName(tr,"kHs 3-Band EQ",false,1) -- bandpass shape
  reaper.TrackFX_AddByName(tr,"IVGI2",false,1) -- 30% drive
  reaper.TrackFX_AddByName(tr,"kHs Bitcrush",false,1) -- light 12bit for radio
  reaper.ShowMessageBox("Stage4 LoFi Radio Owned:\nNova HPF300 LPF3.2k\nkHs 3-Band shape\nIVGI2 30%\nkHs Bitcrush 12bit light","Trash",0)
  reaper.Undo_EndBlock("Trash Stage4 Owned",-1)
end
main()
