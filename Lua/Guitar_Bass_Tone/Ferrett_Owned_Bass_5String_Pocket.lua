
-- Owned Bass 5-String Pocket - Ampeg SVTVR Classic + Gods Cab + owned chain
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","BASS 5STR POCKET OWNED",true)
  reaper.TrackFX_AddByName(tr,"Ampeg SVTVR Classic",false,1) -- your owned Ampeg
  reaper.TrackFX_AddByName(tr,"ReaVerb",false,1) -- Gods Cab Ampeg 8x10 SM57 Cap + MD421 Cone 2in
  reaper.TrackFX_AddByName(tr,"TDR Nova",false,1) -- sidechain cut 55Hz dynamic -2dB
  reaper.TrackFX_AddByName(tr,"uaudio_ua_1176",false,1) -- slow attack keep pluck
  reaper.TrackFX_AddByName(tr,"IVGI2",false,1) -- 20%
  reaper.TrackFX_AddByName(tr,"ReaEQ",false,1) -- HPF 28Hz keep B0
  reaper.ShowMessageBox("Bass 5STR Owned:\nAmpeg SVTVR Classic\nGods Cab 8x10 SM57+MD421\nNova sidechain 55Hz -2dB\n1176 slow attack IVGI2 20% ReaEQ HPF28\nB0 only on chorus beat1","Bass",0)
  reaper.Undo_EndBlock("Bass Pocket Owned",-1)
end
main()
