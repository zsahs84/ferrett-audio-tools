
-- Ferrett Guitar Blues Chain Builder - Clean to Edge
-- For blues inspired playing, bends, slides, double stops
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","GTR BLUES EDGE",true)
  local chain = {
    "UAD 610-A", -- preamp color
    "NAM", -- load Fender Blackface / Dumble from ~/Music/NAM_Rig/Amps
    "ReaVerb", -- IR loader
    "UAD Century Channel Strip",
    "Softube Saturation Knob",
    "ValhallaSupermassive",
    "Galaxy Tape Echo"
  }
  for _,fx in ipairs(chain) do reaper.TrackFX_AddByName(tr, fx, false, 1) end
  reaper.ShowMessageBox("Blues Edge Chain:\n610-A light drive > NAM Blackface edge of breakup > ReaVerb IR 1x12 C02 Cap 1in + U87 Room > Century EQ hi cut 9k > Sat 9 o clock > Supermassive 12% > Galaxy 1/8 dotted 12%\n\nTip: Neck pickup, tone 7, play slides into root, bend +1/4 step for basement blues","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Build Guitar Blues Chain",-1)
end
main()
