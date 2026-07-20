
-- Ferrett ToneMatrix Expanded 150 IR Pairings
-- Amps, cabs, mics: C02 M3 C414 MD421 NT5 SM57 SM7B U87 at Cap 1in Cap Edge 2in Cone 1in Edge 2in Room
local amps = {"Ampeg SVT-VR Classic","Ampeg B15N","SWR SM900","Fender Bassman 100T","Mesa Boogie 400+","Orange AD200"}
local cabs = {"1x12","1x15","1x18","2x12","4x10","8x10","4x12"}
local mics1 = {"SM57","MD421","C414","U87","SM7B"}
local mics2 = {"NT5","C02","M3","Room"}
local dist = {"Cap 1in","Cap Edge 2in","Cone 1in","Edge 2in","Room"}
local vibes = {"Sub","Clean","Dirt","Crunch","Distorted","Blues","Grit"}

local presets={}
local idx=1
for _,amp in ipairs(amps) do
 for _,cab in ipairs(cabs) do
  for _,m1 in ipairs(mics1) do
   local d = dist[(idx % #dist)+1]
   local vibe = vibes[(idx % #vibes)+1]
   local m2 = mics2[(idx % #mics2)+1]
   table.insert(presets, {name=string.format("%s %s %s + %s %s [%s]", amp, cab, m1, m2, d, vibe), amp=amp, cab=cab, mic=m1.."+"..m2, dist=d, vibe=vibe})
   idx=idx+1
   if #presets>=150 then break end
  end
  if #presets>=150 then break end
 end
 if #presets>=150 then break end
end

function main()
  local track = reaper.GetSelectedTrack(0,0)
  if not track then reaper.ShowMessageBox("Select bass or guitar track","ToneMatrix 150",0) return end
  local menu=""
  for i=1, math.min(50,#presets) do menu=menu..i.."."..presets[i].name.."|" end
  menu=menu..">More|Next 50|Next 50|Search by vibe"
  gfx.init("ToneMatrix 150", 0, 0, 0, 0, 0)
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  local ret = gfx.showmenu(menu)
  gfx.quit()
  if ret==0 then return end
  local sel = presets[ret]
  if not sel then return end
  reaper.Undo_BeginBlock()
  reaper.TrackFX_AddByName(track, sel.amp, false, 1)
  local rv = reaper.TrackFX_AddByName(track, "ReaVerb", false, 1)
  reaper.ShowMessageBox("Loaded: "..sel.name.."\nNow load IR matching:\nCab: "..sel.cab.."\nMic: "..sel.mic.."\nDist: "..sel.dist.."\nVibe: "..sel.vibe.."\n\nIR folder ~/Music/NAM_Rig/IRs","ToneMatrix 150",0)
  reaper.Undo_EndBlock("Ferrett: ToneMatrix "..sel.name,-1)
end
main()
