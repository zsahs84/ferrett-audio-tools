
-- Ferrett Gateway ToneMatrix 150 - Owned NAMs + IRs - Gateway loader
-- Uses your actual NAM captures and IR collections
local nams = {
  "1976 Fender Princeton Reverb Silverface Clean",
  "Ampeg SVT 4 Pro Clean", "Ampeg SVT 4 Pro Dirt", "Ampeg SVT Classic", "Ampeg SVT-VR Classic",
  "Mesa JP2C Clean", "Mesa JP2C Edge", "Mesa JP2C Crunch", "Mesa Dual Rect Orange", "Mesa Dual Rect Red",
  "Peavey 6505 Clean", "Peavey 6505 Crunch", "Peavey 6505 Red-High",
  "Laney Clean", "Laney LC15 Greenback Crunch",
  "Matchless Clean", "Matchless Edge", "Matchless Drive Klon", "Matchless Drive BB", "Matchless Fulldrive",
  "GK BASS .75", "SWR Bass 350 DI", "SWR Bass 350 Mic", "SWR WorkingPro 700",
  "JCM800", "Orange Tiny Terror", "Orange Dual Terror"
}
local irs = {
  "Bogren Heaviest Cab SM57 Cap 1in",
  "Bogren Jens Bogren Lead C414 Cone",
  "Gods Cab 1.4 4x12 SM57 Cap 1in + MD421 Cone 2in",
  "Gods Cab 1.4 1x12 C02 Cap Edge 2in + U87 Room",
  "Gods Cab 1.4 Ampeg 8x10 SM57 Cap + NT5 Room",
  "Ampeg 8x10 SM57 + MD421",
  "Bass Cab Sim 1x15 C02"
}
function main()
  local track = reaper.GetSelectedTrack(0,0)
  if not track then reaper.ShowMessageBox("Select bass or guitar track","ToneMatrix Gateway",0) return end
  local menu=""
  for i=1, math.min(25,#nams) do menu=menu..i.."."..nams[i].." + "..irs[(i%#irs)+1].."|" end
  menu=menu..">More NAMs|"
  for i=26, math.min(50,#nams) do menu=menu..i.."."..nams[i].."|" end
  gfx.init("ToneMatrix Gateway", 0, 0, 0, 0, 0)
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  local ret = gfx.showmenu(menu)
  gfx.quit()
  if ret==0 then return end
  local nam = nams[ret] or nams[1]
  local ir = irs[(ret%#irs)+1]
  reaper.Undo_BeginBlock()
  local gw = reaper.TrackFX_AddByName(track, "Gateway", false, 1)
  reaper.ShowMessageBox("Loaded Gateway ToneMatrix:\nNAM: "..nam.."\nIR: "..ir.."\n\nLoad NAM from ~/Music/NAM_Rig/Amps\nLoad IR in same Gateway window from ~/Music/NAM_Rig/IRs\nNo separate ReaVerb needed unless you want room blend.\n\nCompelling reason to use Ampeg SVTVR Classic plugin instead: when you want zero latency tracking without NAM latency, or clean SVT with Ultra Lo switch.", "ToneMatrix Gateway",0)
  reaper.Undo_EndBlock("Ferrett: ToneMatrix Gateway "..nam, -1)
end
main()
