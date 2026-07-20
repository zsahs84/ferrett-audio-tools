
-- Ferrett Gateway Bass 5-String Pocket - Owned Only - NAM + IR in Gateway
-- Uses Gateway plugin to load NAM + IR together. No separate ReaVerb needed unless blending room.
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "BASS 5STR GATEWAY", true)
  -- Chain: tuner -> Gateway (NAM+IR) -> TDR Nova -> 1176 -> IVGI2 -> ReaEQ HPF28
  reaper.TrackFX_AddByName(tr, "bx_tuner", false, 1) -- if you have, else JS tuner
  local gw = reaper.TrackFX_AddByName(tr, "Gateway", false, 1) -- Loads NAM + IR
  reaper.TrackFX_AddByName(tr, "TDR Nova", false, 1)
  reaper.TrackFX_AddByName(tr, "uaudio_ua_1176", false, 1) -- your owned 1176
  reaper.TrackFX_AddByName(tr, "IVGI2", false, 1)
  reaper.TrackFX_AddByName(tr, "ReaEQ", false, 1)
  reaper.ShowMessageBox(
    "BASS 5-String Gateway Chain Built (Owned Only)\n\n"..
    "1 bx_tuner (or ReaTune) check B0 intonation\n"..
    "2 Gateway: Load NAM from ~/Music/NAM_Rig/Amps\n"..
    "   Recommended NAMs:\n"..
    "   - Ampeg SVT 4 Pro Clean for pocket verse (E1-A1 foundation)\n"..
    "   - SWR Bass 350 DI for ghost note pop (D2-G2)\n"..
    "   - GK BASS .75 for blues slide\n"..
    "   Load IR in Gateway same window:\n"..
    "   - Gods Cab 1.4 Ampeg 8x10 SM57 Cap 1in + MD421 Cone 2in blend (inside Gateway IR loader)\n"..
    "   - or Bogren Digital 1x15 for sub ritual\n"..
    "   Keep IR in Gateway, no need for separate ReaVerb unless you want room blend.\n\n"..
    "3 TDR Nova: dynamic cut 55Hz -2dB triggered by kick (sidechain)\n"..
    "4 1176: attack 5 (slow) release 5 ratio 4 2-4dB GR to keep pluck\n"..
    "5 IVGI2 Drive 20% for basement dirt, only one saturator active\n"..
    "6 ReaEQ HPF 28Hz to keep B0 but control sub\n\n"..
    "Tip: Play B0 only on beat 1 chorus entry. Play 5ms early vs drums 3-7ms late for pocket.",
    "Ferrett Bass Gateway",0)
  reaper.Undo_EndBlock("Ferrett: Gateway Bass 5String Pocket", -1)
end
main()
