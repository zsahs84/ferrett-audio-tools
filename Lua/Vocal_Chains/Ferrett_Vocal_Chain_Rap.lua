
-- Ferrett Vocal Chain - Percussive Rap Verse (SM58 tight)
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "VOX RAP TIGHT", true)
  local chain = {"TDR Nova", "UAD 610-B", "1176", "kHs Dynamics", "IVGI2", "UAD Pure Plate"}
  for _, fx in ipairs(chain) do reaper.TrackFX_AddByName(tr, fx, false, 1) end
  reaper.ShowMessageBox("Rap chain built.\n1 TDR Nova HPF 90Hz cut 350Hz\n2 610-B pre\n3 1176 attack 3 release 5 ratio 4\n4 kHs Gate\n5 IVGI2 20%\n6 Pure Plate 0.9s 8%","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Build Rap Vocal Chain", -1)
end
main()
