
-- Ferrett Gateway Guitar Blues Edge - Owned Only
-- Blues inspired, bends, slides, double stops
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "GTR BLUES EDGE GATEWAY", true)
  reaper.TrackFX_AddByName(tr, "uaudio_610_a", false, 1) -- your owned 610 A
  local gw = reaper.TrackFX_AddByName(tr, "Gateway", false, 1)
  reaper.TrackFX_AddByName(tr, "uaudio_century_channel_strip", false, 1)
  reaper.TrackFX_AddByName(tr, "kHs 3-Band EQ", false, 1)
  reaper.TrackFX_AddByName(tr, "Saturation Knob", false, 1)
  reaper.TrackFX_AddByName(tr, "ValhallaSupermassive", false, 1)
  reaper.TrackFX_AddByName(tr, "uaudio_galaxy_tape_echo", false, 1)
  reaper.ShowMessageBox(
    "GTR BLUES EDGE Gateway (Owned)\n\n"..
    "1 610-A light drive input +4dB for color\n"..
    "2 Gateway: NAM + IR together\n"..
    "   NAM: 1976 Fender Princeton Reverb Silverface Clean\n"..
    "        or Matchless Edge (Klon) for breakup\n"..
    "        or JCM800 low gain for double stops\n"..
    "   IR: Gods Cab 1.4 1x12 C02 Cap 1in + U87 Room 15% (load both in Gateway IR if it supports dual, else load Cap in Gateway and add Room via second instance or Sound City)\n"..
    "   Keep IR in Gateway, phase aligned, lower CPU than ReaVerb\n"..
    "3 Century Channel high cut 9k to keep space for vocal air\n"..
    "4 kHs 3-Band EQ cut 350Hz -2dB for mud\n"..
    "5 Saturation Knob 9 o clock for basement edge\n"..
    "6 Supermassive 12% Scorpio preset for air\n"..
    "7 Galaxy Tape Echo 1/8 dotted 12% wow 10%\n\n"..
    "Technique: Neck pickup tone 7, slides into root from b3, bends +1/4 step, double stops 3rd+6th.",
    "Ferrett Guitar Blues",0)
  reaper.Undo_EndBlock("Ferrett: Gateway Guitar Blues Edge", -1)
end
main()
