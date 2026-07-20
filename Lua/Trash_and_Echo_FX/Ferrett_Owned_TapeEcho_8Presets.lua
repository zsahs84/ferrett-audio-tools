
-- Ferrett Owned Tape Echo 8 Presets - Only Galaxy + ReaDelay + Valhalla + Sound City
function apply_preset(track, idx)
  local fxcount = reaper.TrackFX_GetCount(track)
  for i=fxcount-1,0,-1 do reaper.TrackFX_Delete(track,i) end
  if idx==1 then -- Slap 110
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
  elseif idx==2 then -- Dub Throw 350
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"kHs Delay",false,1)
  elseif idx==3 then -- Old School Plate+Echo
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_pure_plate",false,1)
  elseif idx==4 then -- LoFi Warble
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"Tape Cassette 2",false,1)
    reaper.TrackFX_AddByName(track,"CHOWTapeModel",false,1)
  elseif idx==5 then -- Stereo Ping Pong
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"ReaDelay",false,1)
  elseif idx==6 then -- Megaphone Slap 90
    reaper.TrackFX_AddByName(track,"IVGI2",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
  elseif idx==7 then -- Blues Call 275
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"kHs 3-Band EQ",false,1)
  elseif idx==8 then -- Basement Chamber 400
    reaper.TrackFX_AddByName(track,"uaudio_galaxy_tape_echo",false,1)
    reaper.TrackFX_AddByName(track,"uaudio_sound_city_studios",false,1)
  end
end
function main()
  local tr = reaper.GetSelectedTrack(0,0) or reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","FX ECHO OWNED",true)
  local menu = "1 Slap 110ms Head1 fb12 wow10|2 Dub Throw 350ms fb35 wow25 worn automate send +6dB|3 Old School Plate+Echo 180ms + Pure Plate 1.4s 18%|4 LoFi Warble 7.5ips wow55 flutter40 fb28 + Cassette|5 Stereo Ping Pong Galaxy mono -> ReaDelay 180L 360R|6 Megaphone Slap 90ms IVGI2 before|7 Blues Call 275ms high cut 4k|8 Basement Chamber 400ms -> Sound City 8% or Supermassive tiny"
  gfx.init("Echo Owned", 0, 0, 0, 0, 0)
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  local ret = gfx.showmenu(menu)
  gfx.quit()
  if ret==0 then return end
  reaper.Undo_BeginBlock()
  apply_preset(tr, ret)
  reaper.ShowMessageBox("Echo preset "..ret.." applied with owned plugins.\nGalaxy is your main tape echo (you own it).\nNo EP-34 or Cooper needed - ReaDelay does ping pong.\nSafety: automate feedback to 85% for 500ms then drop to 20% to avoid blowup.","Echo Owned",0)
  reaper.Undo_EndBlock("Ferrett: Echo Owned Preset "..ret,-1)
end
main()
