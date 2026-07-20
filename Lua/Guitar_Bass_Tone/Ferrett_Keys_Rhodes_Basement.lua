
-- Ferrett Keys Rhodes Basement Builder
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","KEYS RHODES BASEMENT",true)
  reaper.TrackFX_AddByName(tr,"VB-Dandy",false,1)
  reaper.TrackFX_AddByName(tr,"UAD Pure Plate",false,1)
  reaper.TrackFX_AddByName(tr,"TDR Kotelnikov",false,1)
  reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1)
  reaper.ShowMessageBox("Rhodes Basement:\nVB-Dandy soft, Pure Plate 1.2s 18%, Kotelnikov 1dB glue, CHOW 7.5ips wow 20% for basement warble. Play 7th chords, voice low, leave space for guitar slides","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Rhodes Basement",-1)
end
main()
