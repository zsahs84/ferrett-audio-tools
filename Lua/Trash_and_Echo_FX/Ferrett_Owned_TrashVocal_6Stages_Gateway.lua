
-- Ferrett Owned Trash Vocal 6 Stages - Only owned plugins - Gateway not needed for vox but chains use your inventory
function build_chain(track, stage)
  -- clear FX
  local fxcount = reaper.TrackFX_GetCount(track)
  for i=fxcount-1,0,-1 do reaper.TrackFX_Delete(track,i) end
  if stage==1 then -- Mild Tape
    reaper.TrackFX_AddByName(track,"CHOWTapeModel",false,1)
    reaper.TrackFX_AddByName(track,"Saturation Knob",false,1)
    reaper.TrackFX_AddByName(track,"kHs Stereo",false,1)
    reaper.TrackFX_AddByName(track,"ValhallaSupermassive",false,1)
  elseif stage==2 then -- Warm Cassette
    reaper.TrackFX_AddByName(track,"Tape Cassette 2",false,1)
    reaper.TrackFX_AddByName(track,"CHOWTapeModel",false,1)
  elseif stage==3 then -- Crunch
    reaper.TrackFX_AddByName(track,"kHs Distortion",false,1)
    reaper.TrackFX_AddByName(track,"Saturation Knob",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_610_a",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_ua_1176",false,1)
  elseif stage==4 then -- LoFi Radio
    reaper.TrackFX_AddByName(track,"TDR Nova",false,1)
    reaper.TrackFX_AddByName(track,"kHs 3-Band EQ",false,1)
    reaper.TrackFX_AddByName(track,"IVGI2",false,1)
    reaper.TrackFX_AddByName(track,"kHs Bitcrush",false,1)
  elseif stage==5 then -- Telephone AM
    reaper.TrackFX_AddByName(track,"kHs 3-Band EQ",false,1)
    reaper.TrackFX_AddByName(track,"TDR Nova",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"CHOWTapeModel",false,1)
  elseif stage==6 then -- Beastie Megaphone Owned
    reaper.TrackFX_AddByName(track,"kHs 3-Band EQ",false,1)
    reaper.TrackFX_AddByName(track,"kHs Distortion",false,1)
    reaper.TrackFX_AddByName(track,"Saturation Knob",false,1)
    reaper.TrackFX_AddByName(track,"IVGI2",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_610_b",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_ua_1176",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"kHs Pitch Shifter",false,1)
    reaper.TrackFX_AddByName(track,"kHs Compressor",false,1)
  end
end
function main()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  local opts = "Stage1 Mild Tape CHOW+Sat 30%|Stage2 Warm Cassette TapeCassette2 Worn|Stage3 Crunch kHsDist+Sat+610A+1176 all buttons|Stage4 LoFi Radio Nova HPF300 LPF3.2k + kHs + IVGI2|Stage5 Telephone AM kHs HPF400 LPF3.5 boost2k + Galaxy150ms|Stage6 Beastie Megaphone Owned bandpass500-4k Dist75% Galaxy110ms +7c double"
  gfx.init("Trash Vocal Owned", 0, 0, 0, 0, 0)
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  local ret = gfx.showmenu(opts)
  gfx.quit()
  if ret==0 then return end
  reaper.Undo_BeginBlock()
  build_chain(tr, ret)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","VOX TRASH ST"..ret.." OWNED",true)
  reaper.Undo_EndBlock("Ferrett: Trash Vocal Stage "..ret.." Owned",-1)
end
main()
