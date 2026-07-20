
-- Owned Guitar Blues Edge - Matchless Edge NAM + Gods Cab + Volt bundle
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","GTR BLUES EDGE OWNED",true)
  reaper.TrackFX_AddByName(tr,"uaudio_610_a",false,1)
  -- NAM loader - use your NAM plugin, load Matchless Edge from ~/Music/NAM_Rig/Amps
  reaper.TrackFX_AddByName(tr,"NAM",false,1)
  reaper.TrackFX_AddByName(tr,"ReaVerb",false,1) -- Gods Cab 1.4 SM57 Cap1in + U87 Room
  reaper.TrackFX_AddByName(tr,"uaudio_century_channel_strip",false,1) -- high cut 9k
  reaper.TrackFX_AddByName(tr,"Saturation Knob",false,1) -- 9 o clock
  reaper.TrackFX_AddByName(tr,"ValhallaSupermassive",false,1) -- 12%
  reaper.TrackFX_AddByName(tr,"uaudio_galaxy_tape_echo",false,1) -- 1/8 dotted 12%
  reaper.ShowMessageBox("Blues Edge Owned:\nMatchless Edge NAM\nGods Cab SM57 Cap1in+U87 Room\n610-A Century HC9k Sat9 Supermassive12% Galaxy 1/8 dotted\nNeck pickup tone7 bend +1/4 step","Guitar",0)
  reaper.Undo_EndBlock("GTR Blues Edge Owned",-1)
end
main()
