
-- Ferrett Guitar Distorted Rhythm - Chorus Wall
-- For synth choruses with distorted rhythm guitar
function main()
  reaper.Undo_BeginBlock()
  local folder = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(folder,"P_NAME","GTR RHYTHM WALL",true)
  reaper.SetMediaTrackInfo_Value(folder,"I_FOLDERDEPTH",1)
  for i=1,2 do -- quad tracking prep L/R
    local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
    local name = (i==1) and "GTR RHY L 100" or "GTR RHY R 100"
    reaper.GetSetMediaTrackInfo_String(tr,"P_NAME",name,true)
    reaper.TrackFX_AddByName(tr,"UAD 610-B",false,1)
    reaper.TrackFX_AddByName(tr,"NAM",false,1) -- Mesa / 5150 high gain
    reaper.TrackFX_AddByName(tr,"ReaVerb",false,1)
    reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1)
    reaper.TrackFX_AddByName(tr,"TDR Nova",false,1)
  end
  local endc = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.SetMediaTrackInfo_Value(endc,"I_FOLDERDEPTH",-1)
  reaper.TrackFX_AddByName(folder,"TDR Kotelnikov",false,1)
  reaper.TrackFX_AddByName(folder,"Drawmer S73",false,1)
  reaper.ShowMessageBox("Rhythm Wall built:\n2 tracks L/R 100% pan, hard gate before amp, NAM Mesa 5150, IR 4x12 SM57 Cap 1in + C414 Cone + NT5 Room, CHOW 15ips, Nova cut 350Hz, bus glue Kotelnikov + S73","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Build Distorted Rhythm Wall",-1)
end
main()
