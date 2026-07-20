
-- Owned Distorted Rhythm Wall - Mesa JP2C NAM + Bogren + owned comps
function main()
  reaper.Undo_BeginBlock()
  local folder = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(folder,"P_NAME","GTR RHYTHM WALL OWNED",true)
  reaper.SetMediaTrackInfo_Value(folder,"I_FOLDERDEPTH",1)
  for i=1,2 do
    local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
    reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","GTR RHY "..(i==1 and "L" or "R").." 100 OWNED",true)
    reaper.TrackFX_AddByName(tr,"uaudio_610_b",false,1)
    reaper.TrackFX_AddByName(tr,"NAM",false,1) -- Mesa JP2C Red-High from your rigs
    reaper.TrackFX_AddByName(tr,"ReaVerb",false,1) -- Bogren Heaviest Cab 4x12 SM57+C414+NT5
    reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1) -- 15ips
    reaper.TrackFX_AddByName(tr,"TDR Nova",false,1) -- cut350 -2dB
  end
  local endc = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.SetMediaTrackInfo_Value(endc,"I_FOLDERDEPTH",-1)
  reaper.TrackFX_AddByName(folder,"TDR Kotelnikov",false,1)
  reaper.TrackFX_AddByName(folder,"Drawmer S73",false,1)
  reaper.ShowMessageBox("Rhythm Wall Owned:\nMesa JP2C Red-High NAM + Bogren 4x12 SM57 C414 NT5\nCHOW 15ips Nova cut350 Kotelnikov 1.5dB S73 snap\nQuad track L/R 100%","Guitar",0)
  reaper.Undo_EndBlock("GTR Wall Owned",-1)
end
main()
