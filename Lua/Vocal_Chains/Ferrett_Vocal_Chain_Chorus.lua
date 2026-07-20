
-- Ferrett Vocal Chain - Melodic Chorus (SM58 wide)
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "VOX CHORUS WIDE", true)
  local chain = {"TDR Nova", "UAD Century Channel Strip", "LA-2A", "Tape Cassette 2", "ValhallaSupermassive", "Galaxy Tape Echo"}
  for _, fx in ipairs(chain) do reaper.TrackFX_AddByName(tr, fx, false, 1) end
  reaper.ShowMessageBox("Chorus chain built.\n1 TDR Nova Air boost\n2 Century Channel low lift\n3 LA2A 3-5dB\n4 Tape Cassette 10%\n5 Supermassive Hall 18%\n6 Galaxy Echo 1/8","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Build Chorus Vocal Chain", -1)
end
main()
