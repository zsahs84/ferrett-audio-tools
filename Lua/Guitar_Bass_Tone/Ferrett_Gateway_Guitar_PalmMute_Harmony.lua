
-- Ferrett Gateway Palm Mute Harmony Matching Bass - Owned Only
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "GTR PALM MUTE HARMONY GATEWAY", true)
  reaper.TrackFX_AddByName(tr, "kHs Gate", false, 1)
  reaper.TrackFX_AddByName(tr, "uaudio_610_b", false, 1)
  reaper.TrackFX_AddByName(tr, "Gateway", false, 1)
  reaper.TrackFX_AddByName(tr, "kHs 3-Band EQ", false, 1)
  reaper.ShowMessageBox(
    "PALM MUTE HARMONY Gateway (Owned)\n\n"..
    "1 kHs Gate thresh -28dB tight\n"..
    "2 610-B\n"..
    "3 Gateway NAM+IR:\n"..
    "   NAM: SWR Bass 350 or GK BASS .75 low gain or Marshall Plexi Classic clean edge\n"..
    "        (yes bass amp for guitar palm mute gives lock)\n"..
    "   IR: Gods Cab 4x12 M3 Edge 2in or Ampeg 8x10 Edge for tight low end\n"..
    "   Keep IR in Gateway\n"..
    "4 kHs 3-Band HPF 180Hz LPF 5kHz blend -12dB under bass\n\n"..
    "Play bass root octave up, palm mute 8ths, push 5ms early to match bass pocket. Bass early 5ms, drums late 3-7ms, guitar locked to bass = basement groove.",
    "Ferrett Palm Mute",0)
  reaper.Undo_EndBlock("Ferrett: Gateway Palm Mute Harmony", -1)
end
main()
