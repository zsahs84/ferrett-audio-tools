
-- Ferrett Velocity Stalk Fix
-- AI often prints velocity 100 for every note. This restores musical shape for MPK Mini workflow
function main()
  local take = reaper.MIDIEditor_GetTake(reaper.MIDIEditor_GetActive())
  if not take then return end
  reaper.Undo_BeginBlock()
  local _, nc = reaper.MIDI_CountEvts(take)
  -- detect stalk: if >80% notes same velocity
  local hist = {}
  for i=0, nc-1 do
    local _,_,_,_,_,_,_,vel = reaper.MIDI_GetNote(take,i)
    hist[vel] = (hist[vel] or 0)+1
  end
  local maxc = 0 for _,c in pairs(hist) do if c>maxc then maxc=c end end
  if maxc / math.max(1,nc) < 0.8 then return end -- not a stalk
  -- rebuild with downbeat emphasis
  local notes = {}
  for i=0, nc-1 do
    local _,sel,muted,s,e,ch,pitch,vel = reaper.MIDI_GetNote(take,i)
    table.insert(notes, {idx=i,s=s,pitch=pitch})
  end
  table.sort(notes, function(a,b) return a.s < b.s end)
  for i, n in ipairs(notes) do
    local is_down = (i % 4 == 1)
    local base = is_down and 108 or 88
    local jitter = math.random(-10,10)
    reaper.MIDI_SetNote(take, n.idx, nil,nil,nil,nil,nil,nil, math.max(20,math.min(127,base+jitter)), true)
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Ferrett: Velocity Stalk Fix", -1)
end
main()
