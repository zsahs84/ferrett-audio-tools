
-- Owned Only - EQ Rap Vox using TDR Nova + kHs 3-Band + 610-B
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","EQ RAP VOX OWNED",true)
  reaper.TrackFX_AddByName(tr,"TDR Nova",false,1) -- HPF 90Hz, cut 350Hz -2.5dB dynamic, deess 5.5kHz
  reaper.TrackFX_AddByName(tr,"kHs 3-Band EQ",false,1) -- +2dB 2.5kHz presence
  reaper.TrackFX_AddByName(tr,"uaudio_610_b",false,1) -- bright preamp
  reaper.ShowMessageBox("Rap Vox EQ Owned:\nTDR Nova HPF90 cut350 dyn -2.5dB deess5.5k -3dB\nkHs 3-Band +2dB 2.5kHz Q1.2\n610-B light drive","Owned",0)
  reaper.Undo_EndBlock("Owned EQ Rap Vox",-1)
end
main()
