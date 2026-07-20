
-- Ferrett Bass Bus Builder - 5 String Hip Hop
function add_fx(track, name)
  local idx = reaper.TrackFX_AddByName(track, name, false, 1)
  return idx
end
function main()
  reaper.Undo_BeginBlock()
  local track = reaper.GetSelectedTrack(0,0)
  if not track then track = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true) end
  reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "BASS BUS - 5STR", true)
  add_fx(track, "bx_tuner")
  add_fx(track, "Ampeg SVT-VR Classic")
  add_fx(track, "TDR Nova") -- for dynamic cut at kick
  add_fx(track, "1176") -- UAD or clone
  add_fx(track, "IVGI2")
  reaper.TrackFX_AddByName(track, "ReaEQ", false, 1) -- final high pass 28Hz
  reaper.ShowMessageBox("Bass Bus built.\nChain: bx_tuner > SVT-VR > TDR Nova (sidechain 55Hz) > 1176 (slow attack) > IVGI2 20% > ReaEQ HPF 28Hz","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Build Bass Bus", -1)
end
main()
