
-- Ferrett Palm Mute Single Note Harmony - Matches Bass
-- Plays bass root octave up, muted 8ths, sits under bass
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","GTR PALM MUTE HARMONY",true)
  reaper.TrackFX_AddByName(tr,"ReaGate",false,1)
  reaper.TrackFX_AddByName(tr,"UAD 610-B",false,1)
  reaper.TrackFX_AddByName(tr,"NAM",false,1) -- Ampeg SVT guitar mode or low gain Marshall
  reaper.TrackFX_AddByName(tr,"ReaVerb",false,1) -- 4x12 M3 Edge 2in
  reaper.TrackFX_AddByName(tr,"ReaEQ",false,1)
  reaper.ShowMessageBox("Palm Mute Harmony:\nGate thresh -28dB, 610-B, NAM low gain, IR M3 Edge 2in, EQ HPF 180Hz LPF 5kHz, blend -12dB under bass.\nPlay bass root octave up, palm mute, 8ths, slight push 5ms early to match bass pocket","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Palm Mute Harmony",-1)
end
main()
