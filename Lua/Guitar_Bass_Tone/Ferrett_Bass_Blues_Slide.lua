
-- Ferrett Bass Blues Slide Builder - 5 string blues techniques
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","BASS BLUES SLIDE",true)
  reaper.TrackFX_AddByName(tr,"bx_tuner",false,1)
  reaper.TrackFX_AddByName(tr,"Ampeg B15N",false,1)
  reaper.TrackFX_AddByName(tr,"IVGI2",false,1)
  reaper.TrackFX_AddByName(tr,"UAD LA-2A",false,1)
  reaper.TrackFX_AddByName(tr,"ValhallaSupermassive",false,1)
  reaper.ShowMessageBox("Blues Slide Bass:\nB15N warm, IVGI2 drive 25%, LA2A 3dB, Supermassive 5% room for slide tails.\nTechnique: Slide into root from b3, use D2 and G2 for ghost pops, fret noise ON.","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Bass Blues Slide",-1)
end
main()
