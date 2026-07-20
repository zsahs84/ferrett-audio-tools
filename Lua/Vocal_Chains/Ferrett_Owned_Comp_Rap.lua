
-- Owned Only - Comp Rap using 1176 + kHs Dynamics Gate + Kotelnikov
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","COMP RAP OWNED",true)
  reaper.TrackFX_AddByName(tr,"uaudio_ua_1176",false,1) -- attack3 release5 ratio4 4-7dB
  reaper.TrackFX_AddByName(tr,"kHs Dynamics",false,1) -- gate thresh -32dB
  reaper.TrackFX_AddByName(tr,"TDR Kotelnikov",false,1) -- gentle 1dB glue sidechain HPF120
  reaper.ShowMessageBox("Comp Rap Owned:\n1176 A3R5 ratio4 4-7dB GR\nkHs Dynamics gate -32dB kill room\nKotelnikov 1dB ratio1.2 att20 sidechain HPF120","Owned",0)
  reaper.Undo_EndBlock("Owned Comp Rap",-1)
end
main()
