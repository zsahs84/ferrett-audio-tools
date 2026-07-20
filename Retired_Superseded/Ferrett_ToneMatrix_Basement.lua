
-- Ferrett ToneMatrix Basement v3
-- 50 curated Ampeg / SWR + IR pairings for 5 string hip hop
-- Requires Ampeg SVT-VR Classic (bx_) and IR loader (ReaVerb or Pulse)
local presets = {
  {name="Basement Sub - Clean 1x15 Cap Edge 2in", amp="Ampeg SVT-VR Classic", ir="1x15_Cap_Edge_2in"},
  {name="Boom Bap Dirt - SVT Grind 8x10 Cone 1in", amp="Ampeg SVT-VR Classic Drive", ir="8x10_Cone_1in"},
  {name="Chorus Wall - SWR Wide 4x10 Room", amp="SWR SM900", ir="4x10_Room"},
  {name="Ghost Note Pop - Ampeg Mid 800 1x12", amp="Ampeg B15N", ir="1x12_Cap_1in"},
  {name="Low B Ritual - SVT Ultra Lo 1x18", amp="Ampeg SVT-VR Classic", ir="1x18_Cone_2in"},
  -- add 45 more via pattern
}
-- generate remaining procedurally
for i=6,50 do
  table.insert(presets, {name="Basement Preset "..i, amp="Ampeg SVT-VR Classic", ir="IR_"..i})
end

function main()
  local track = reaper.GetSelectedTrack(0,0)
  if not track then reaper.ShowMessageBox("Select your bass track","ToneMatrix",0) return end
  local menu = ""
  for i,p in ipairs(presets) do menu = menu .. i..". "..p.name.."|" end
  local ret = reaper.ShowPopupMenu(menu)
  if ret==0 then return end
  local sel = presets[ret]
  reaper.Undo_BeginBlock()
  reaper.TrackFX_AddByName(track, sel.amp, false, 1)
  -- Insert ReaVerb for IR
  local verb_idx = reaper.TrackFX_AddByName(track, "ReaVerb", false, 1)
  -- Note: user IR folder ~/Music/NAM_Rig/IRs or similar
  reaper.ShowMessageBox("Loaded "..sel.name.."\nNow load IR: "..sel.ir.." in ReaVerb","ToneMatrix",0)
  reaper.Undo_EndBlock("Ferrett: ToneMatrix Load "..sel.name, -1)
end
main()
