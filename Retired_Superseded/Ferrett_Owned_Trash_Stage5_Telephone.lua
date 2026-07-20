
-- Owned Trash Stage5 Telephone AM - kHs EQ + Galaxy slap + CHOW
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","TRASH STAGE5 TELEPHONE OWNED",true)
  reaper.TrackFX_AddByName(tr,"kHs 3-Band EQ",false,1) -- HPF400 LPF3.5k boost2k +4dB
  reaper.TrackFX_AddByName(tr,"TDR Nova",false,1) -- boost 2k +4dB Q1.5
  reaper.TrackFX_AddByName(tr,"uaudio_galaxy_tape_echo",false,1) -- 150ms slap fb15% you own Galaxy
  reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1) -- 7.5ips
  reaper.ShowMessageBox("Stage5 Telephone Owned:\nkHs HPF400 LPF3.5k boost2k+4dB\nNova Q1.5\nGalaxy 150ms slap 15%\nCHOW 7.5ips","Trash",0)
  reaper.Undo_EndBlock("Trash Stage5 Owned",-1)
end
main()
