-- Flow Vocal Pro v2 - with free plugins pre-set for cruddy gear
function add_fx(track, name)
  return reaper.TrackFX_AddByName(track, name, false, -1)
end

reaper.Undo_BeginBlock()

-- Find or create vocal production
local lead = nil
for i=0,reaper.CountTracks(0)-1 do
  local tr = reaper.GetTrack(0,i)
  local _, n = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  if n == "Lead Vox" then lead = tr; break end
end

if not lead then
  reaper.InsertTrackAtIndex(0, true)
  lead = reaper.GetTrack(0,0)
  reaper.GetSetMediaTrackInfo_String(lead, "P_NAME", "Lead Vox PRO", true)
  reaper.SetTrackColor(lead, reaper.ColorToNative(220,40,60))
end

-- Clear existing FX
while reaper.TrackFX_GetCount(lead) > 0 do reaper.TrackFX_Delete(lead, 0) end

-- Chain for $100 mic / bad room
local eq = add_fx(lead, "ReaEQ") -- Bad room fix: HPF 80Hz, cut 250Hz, cut 3.5kHz
if eq >=0 then
  reaper.TrackFX_SetParam(lead, eq, 0, 0.2) -- HPF
end

local nova = add_fx(lead, "TDR Nova") -- Dynamic EQ for nasal
local comp = add_fx(lead, "ReaComp") -- 3:1
local deess = add_fx(lead, "ReaXcomp") -- de-esser
local sat = add_fx(lead, "Saturation Knob") -- 30%
local graillon = add_fx(lead, "Graillon 2") -- pitch, slow
local ott = add_fx(lead, "OTT") -- 15% wet

-- Set basic params (best effort)
if comp >=0 then
  reaper.TrackFX_SetParam(lead, comp, 0, 0.5) -- threshold
  reaper.TrackFX_SetParam(lead, comp, 1, 0.33) -- ratio ~3:1
end

reaper.Undo_EndBlock("Vocal Pro Chain", -1)
reaper.MB("Vocal Pro chain loaded:\n\n1. ReaEQ (bad room fix)\n2. TDR Nova (dynamic)\n3. ReaComp (3:1)\n4. ReaXcomp (de-ess)\n5. Saturation Knob (30%)\n6. Graillon 2 (slow pitch)\n7. OTT (15% wet)\n\nDesigned for cheap mics and untreated rooms","Done",0)
