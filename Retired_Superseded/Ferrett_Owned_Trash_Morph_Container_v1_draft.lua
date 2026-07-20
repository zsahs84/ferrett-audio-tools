
-- Owned Trash Morph Container - One knob 0-100 mild to megaphone using only owned FX
-- Builds FX Container with macro via ReaLearn style? Simplified version uses 6 FX in series with wet/dry automated via knob track
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","TRASH MORPH CONTAINER OWNED",true)
  -- Add container (REAPER 7.76 FX Container)
  local container_idx = reaper.TrackFX_AddByName(tr, "FX Container", false, 1)
  -- Inside container we will add owned chain in order
  -- Since API for container inner FX is limited via script, we add to track and instruct user to drag into container
  local chain = {
    "CHOWTapeModel",
    "Saturation Knob",
    "Tape Cassette 2",
    "kHs Distortion",
    "kHs 3-Band EQ",
    "TDR Nova",
    "uaudio_610_b",
    "uaudio_ua_1176",
    "uaudio_galaxy_tape_echo",
    "kHs Pitch Shifter",
    "IVGI2"
  }
  for _, fx in ipairs(chain) do reaper.TrackFX_AddByName(tr, fx, false, 1) end
  reaper.ShowMessageBox("Trash Morph Container Owned built.\nDrag all FX into FX Container.\nMap Container Macro Knob 1 to:\n0% = CHOW mix30% only\n25% = Tape Cassette wow20\n50% = kHs Dist 0->35%\n75% = kHs 3-Band HPF 80->400 LPF 18k->3.5k\n100% = kHs Dist 75% Sat 2 o clock Galaxy 110ms fb15 610+12 1176 all buttons\nAutomate macro from verse to hook.","Trash Morph",0)
  reaper.Undo_EndBlock("Owned Trash Morph Container",-1)
end
main()
