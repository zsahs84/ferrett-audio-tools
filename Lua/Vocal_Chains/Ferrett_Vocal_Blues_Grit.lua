
-- Ferrett Vocal Blues Grit - Sung chorus with basement grit
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","VOX BLUES GRIT",true)
  local chain={"UAD 610-A","1176","Softube Saturation Knob","UAD Sound City Studios","ValhallaSupermassive","TDR Nova"}
  for _,fx in ipairs(chain) do reaper.TrackFX_AddByName(tr,fx,false,1) end
  reaper.ShowMessageBox("Blues Grit Vox:\n610-A drive input +6dB, 1176 all buttons 10dB GR, Sat 2 o clock, Sound City small room 15%, Supermassive hall 10%, Nova de-ess 6kHz.\nSing 4in off axis, slight cup for proximity, sustain vowels","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Blues Grit Vox",-1)
end
main()
