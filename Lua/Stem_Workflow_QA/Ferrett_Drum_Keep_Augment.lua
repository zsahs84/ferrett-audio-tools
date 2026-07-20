
-- Ferrett Drum Keep Augment
-- When drums from Flow/UVR are good but need weight
-- Adds parallel crush and transient layers without replacing
function main()
  reaper.Undo_BeginBlock()
  local src = reaper.GetSelectedTrack(0,0)
  if not src then return end
  -- parallel crush
  local crush = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(crush, "P_NAME", "DRUMS PARALLEL CRUSH", true)
  reaper.CreateTrackSend(src, crush)
  reaper.TrackFX_AddByName(crush, "1176", false, 1)
  reaper.TrackFX_AddByName(crush, "Decapitator", false, 1)
  reaper.TrackFX_AddByName(crush, "ReaEQ", false, 1)
  -- set crush to -12dB
  reaper.SetMediaTrackInfo_Value(crush, "D_VOL", 0.25)
  reaper.ShowMessageBox("Drums good path:\n1 Parallel crush at -12dB with 1176 all buttons in\n2 Add kHs Transient Shaper +15% attack on original\n3 High pass other at 120Hz to clear kick","Drum Keep",0)
  reaper.Undo_EndBlock("Ferrett: Drum Keep Augment", -1)
end
main()
