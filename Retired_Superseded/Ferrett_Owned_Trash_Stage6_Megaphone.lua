
-- Owned Trash Stage6 Beastie Megaphone - full owned chain
-- Uses kHs Distortion instead of Raw, Galaxy you own, IVGI2, Sat Knob, 610-B, 1176, kHs Pitch Shifter
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","TRASH STAGE6 MEGAPHONE OWNED",true)
  reaper.TrackFX_AddByName(tr,"kHs 3-Band EQ",false,1) -- bandpass 500-4k
  reaper.TrackFX_AddByName(tr,"kHs Distortion",false,1) -- drive75% tone75%
  reaper.TrackFX_AddByName(tr,"Saturation Knob",false,1) -- 2 o clock
  reaper.TrackFX_AddByName(tr,"IVGI2",false,1) -- 80%
  reaper.TrackFX_AddByName(tr,"uaudio_610_b",false,1) -- +12dB
  reaper.TrackFX_AddByName(tr,"uaudio_ua_1176",false,1) -- all buttons
  reaper.TrackFX_AddByName(tr,"uaudio_galaxy_tape_echo",false,1) -- head1 110ms fb15 wow40
  reaper.TrackFX_AddByName(tr,"kHs Pitch Shifter",false,1) -- +7c double
  reaper.TrackFX_AddByName(tr,"kHs Compressor",false,1) -- final clamp
  reaper.ShowMessageBox("Stage6 Megaphone Owned:\nkHs 3-Band BP 500-4k\nkHs Dist 75% Sat 2 o clock IVGI2 80%\n610-B +12dB 1176 all buttons\nGalaxy 110ms fb15 wow40\nkHs Pitch +7c\nSmash and cup SM58 0.5in","Trash",0)
  reaper.Undo_EndBlock("Trash Stage6 Megaphone Owned",-1)
end
main()
