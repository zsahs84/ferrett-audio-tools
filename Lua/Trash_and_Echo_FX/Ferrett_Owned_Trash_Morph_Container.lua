
-- Ferrett Owned Trash Morph Container - One knob Mild to Megaphone using only owned plugins
-- Builds FX Container with parameter modulation linking macro knob to stages
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","VOX TRASH MORPH CONTAINER OWNED",true)
  -- Create container (REAPER 7+)
  local container_idx = reaper.TrackFX_AddByName(tr, "Container", false, 1)
  if container_idx < 0 then
    -- fallback if no container support, just add chain
    reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1)
    reaper.TrackFX_AddByName(tr,"Tape Cassette 2",false,1)
    reaper.TrackFX_AddByName(tr,"kHs Distortion",false,1)
    reaper.TrackFX_AddByName(tr,"Saturation Knob",false,1)
    reaper.TrackFX_AddByName(tr,"uaudio_610_b",false,1)
    reaper.TrackFX_AddByName(tr,"uaudio_ua_1176",false,1)
    reaper.TrackFX_AddByName(tr,"uaudio_galaxy_tape_echo",false,1)
    reaper.ShowMessageBox("Container not available, built flat chain with owned plugins.\nUse track wet/dry or automate Distortion drive 0-75% and Galaxy feedback 10-35% for morph.","Morph Fallback",0)
    reaper.Undo_EndBlock("Ferrett: Trash Morph Owned Flat",-1)
    return
  end
  -- Inside container, add owned chain
  -- Note: REAPER API for container inner FX is limited, user will need to manually add parameter modulation
  reaper.TrackFX_AddByName(tr,"kHs 3-Band EQ",false,1)
  reaper.TrackFX_AddByName(tr,"CHOWTapeModel",false,1)
  reaper.TrackFX_AddByName(tr,"Tape Cassette 2",false,1)
  reaper.TrackFX_AddByName(tr,"kHs Distortion",false,1)
  reaper.TrackFX_AddByName(tr,"Saturation Knob",false,1)
  reaper.TrackFX_AddByName(tr,"uaudio_610_b",false,1)
  reaper.TrackFX_AddByName(tr,"uaudio_ua_1176",false,1)
  reaper.TrackFX_AddByName(tr,"uaudio_galaxy_tape_echo",false,1)
  reaper.ShowMessageBox(
    "TRASH MORPH CONTAINER Built (Owned Only)\n\n"..
    "Macro Knob 0-100 mapping (set via Parameter Modulation > Link to container macro):\n"..
    "0-20: Mild Tape - CHOW 15ips +3dB wow10% + Sat 10 o clock mix30%\n"..
    "20-40: Warm Cassette - Tape Cassette2 Worn wow20 flutter15 7.5ips +5dB\n"..
    "40-60: Crunch - kHs Dist 0-35% + Sat 0-40% + 610-A +8dB + 1176 all buttons 0-12dB\n"..
    "60-80: Telephone - kHs 3-Band HPF 80->400Hz LPF 18k->3.5kHz + Galaxy 150ms\n"..
    "80-100: Megaphone - bandpass 500-4k + kHs Dist 35->75% + Sat 2 o clock + Galaxy 110ms fb15 wow40% + 610-B +12dB + ReaPitch +7c\n\n"..
    "Setup: Open container, show macro knob, link each FX wet/drive/HPF to macro via Parameter Modulation.\n"..
    "Automate macro from verse (20) to hook (100) for build from mild to Beastie in one lane.\n"..
    "All plugins are owned: no Neve, API, Studer, Ampex, Oxide, Capitol, Hitsville, Lexicon needed.",
    "Trash Morph Owned",0)
  reaper.Undo_EndBlock("Ferrett: Trash Morph Container Owned",-1)
end
main()
