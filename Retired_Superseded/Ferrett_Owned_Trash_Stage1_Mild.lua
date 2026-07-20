
-- Owned Trash Stage1 Mild Tape Overdub - CHOW + Sat Knob
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","TRASH STAGE1 MILD TAPE OWNED",true)
  reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1) -- 15ips input+3dB wow10%
  reaper.TrackFX_AddByName(tr,"Saturation Knob",false,1) -- 10 o clock mix30%
  reaper.TrackFX_AddByName(tr,"kHs Stereo",false,1) -- L10 R10 double
  reaper.ShowMessageBox("Stage1 Mild Owned:\nCHOW 15ips +3dB wow10%\nSat Knob 10 o clock mix30%\nkHs Stereo width for double","Trash",0)
  reaper.Undo_EndBlock("Trash Stage1 Owned",-1)
end
main()
