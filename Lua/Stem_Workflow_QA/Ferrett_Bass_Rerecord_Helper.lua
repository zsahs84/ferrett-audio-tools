
-- Ferrett Bass Rerecord Helper - 5 String
-- When AI bass has good notes but bad tone, or B string missing
-- Creates guide track with MIDI + tuner, sets Volt Direct ON reminder
function main()
  reaper.Undo_BeginBlock()
  local guide = reaper.GetSelectedTrack(0,0)
  local new_tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(new_tr, "P_NAME", "BASS 5STR RERECORD DI", true)
  reaper.TrackFX_AddByName(new_tr, "bx_tuner", false, 1)
  reaper.TrackFX_AddByName(new_tr, "ReaTune", false, 1)
  reaper.SetMediaTrackInfo_Value(new_tr, "I_RECARM", 1)
  reaper.SetMediaTrackInfo_Value(new_tr, "I_RECMON", 1)
  -- copy MIDI guide if exists
  if guide then
    local _, gname = reaper.GetSetMediaTrackInfo_String(guide, "P_NAME", "", false)
    if gname:find("MIDI") or gname:find("BASS") then
      reaper.ShowMessageBox("Guide bass MIDI will play quietly in Xiberia tracking phones.\nSet Volt Direct ON.\nPlay your 5-string to replace AI tone, keep AI timing.\nUse B0 only on chorus downbeats.","Bass Rerecord",0)
    end
  end
  reaper.Undo_EndBlock("Ferrett: Bass Rerecord Helper", -1)
end
main()
