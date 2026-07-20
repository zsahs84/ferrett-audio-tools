
-- Ferrett Synth Keep vs Replace Decision
-- Handles three edge cases: pad good but mono, lead out of key, chorus too thin
function main()
  local tr = reaper.GetSelectedTrack(0,0)
  if not tr then return end
  local menu = "Pad good but mono -> widen with Supermassive|Lead out of key -> ReaTune + MIDI convert|Chorus thin -> Build 5 layer stack"
  gfx.init("Synth Fix", 0, 0, 0, 0, 0)
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  local ret = gfx.showmenu(menu)
  gfx.quit()
  if ret==1 then
    reaper.TrackFX_AddByName(tr, "ValhallaSupermassive", false, 1)
    reaper.TrackFX_AddByName(tr, "kHs Stereo", false, 1)
  elseif ret==2 then
    reaper.TrackFX_AddByName(tr, "ReaTune", false, 1)
    reaper.ShowMessageBox("Insert ReaTune to see detected key, then run MIDI From Audio Melody script","Synth Fix",0)
  elseif ret==3 then
    reaper.Main_OnCommand(reaper.NamedCommandLookup("_RS Ferrett_Synth_Stack_Builder"),0)
  end
end
main()
