
-- Ferrett Basement Clean Macro v1.1
-- One click: Ghost Purge + Legato Fix + CC Cleanup + Bass Range + Velocity Stalk
-- Select MIDI items, run
function main()
  math.randomseed(os.time())
  reaper.Undo_BeginBlock()
  -- inline implementations to avoid file dependency
  local take = reaper.MIDIEditor_GetTake(reaper.MIDIEditor_GetActive())
  if not take then
    local item = reaper.GetSelectedMediaItem(0,0)
    if item then take = reaper.GetActiveTake(item) end
  end
  if not take then reaper.ShowMessageBox("Select MIDI item or open MIDI editor","Basement Clean",0) return end
  local _, nc = reaper.MIDI_CountEvts(take)
  -- 1 Ghost Purge < 1/32
  local min_len = 120
  for i=nc-1,0,-1 do
    local _,_,_,s,e,_,_,_ = reaper.MIDI_GetNote(take,i)
    if (e-s) < min_len then reaper.MIDI_DeleteNote(take,i) end
  end
  reaper.MIDI_Sort(take)
  _, nc = reaper.MIDI_CountEvts(take)
  -- 2 Legato gap
  local notes={}
  for i=0,nc-1 do local _,sel,mut,s,e,ch,p,vel = reaper.MIDI_GetNote(take,i) table.insert(notes,{sel=sel,mut=mut,s=s,e=e,ch=ch,p=p,vel=vel}) end
  table.sort(notes,function(a,b) return a.s<b.s end)
  for i=1,#notes-1 do if notes[i].e > notes[i+1].s then notes[i].e = notes[i+1].s - 10 end end
  for i=nc-1,0,-1 do reaper.MIDI_DeleteNote(take,i) end
  for _,n in ipairs(notes) do reaper.MIDI_InsertNote(take,n.sel,n.mut,n.s,n.e,n.ch,n.p,n.vel,true) end
  -- 3 CC cleanup
  local _, cc = reaper.MIDI_CountEvts(take)
  for i=cc-1,0,-1 do local _,_,_,_,msg,ch,msg2,_ = reaper.MIDI_GetCC(take,i) if msg==0xB0 and msg2==1 or msg==0xE0 then reaper.MIDI_DeleteCC(take,i) end end
  -- 4 Bass range
  _, nc = reaper.MIDI_CountEvts(take)
  for i=0,nc-1 do local _,_,_,_,_,_,p,_ = reaper.MIDI_GetNote(take,i) if p < 28 then reaper.MIDI_SetNote(take,i,nil,nil,nil,nil,nil,p+12,nil,true) end end
  reaper.MIDI_Sort(take)
  -- 5 Velocity stalk fix (only if AI printed a flat velocity for >80% of notes)
  _, nc = reaper.MIDI_CountEvts(take)
  local hist = {}
  for i=0, nc-1 do
    local _,_,_,_,_,_,_,vel = reaper.MIDI_GetNote(take,i)
    hist[vel] = (hist[vel] or 0) + 1
  end
  local maxc = 0
  for _,c in pairs(hist) do if c > maxc then maxc = c end end
  if nc > 0 and maxc / nc >= 0.8 then
    local notes = {}
    for i=0, nc-1 do
      local _,_,_,s,_,_,_,_ = reaper.MIDI_GetNote(take,i)
      table.insert(notes, {idx=i, s=s})
    end
    table.sort(notes, function(a,b) return a.s < b.s end)
    for i, n in ipairs(notes) do
      local is_down = (i % 4 == 1)
      local base = is_down and 108 or 88
      local jitter = math.random(-10,10)
      reaper.MIDI_SetNote(take, n.idx, nil,nil,nil,nil,nil,nil, math.max(20,math.min(127,base+jitter)), true)
    end
    reaper.MIDI_Sort(take)
  end
  reaper.Undo_EndBlock("Ferrett: Basement Clean Macro",-1)
  reaper.ShowMessageBox("Clean done: Ghosts purged, legato fixed, CC cleaned, bass range fixed, velocity stalk corrected (if detected)","Basement",0)
end
main()
