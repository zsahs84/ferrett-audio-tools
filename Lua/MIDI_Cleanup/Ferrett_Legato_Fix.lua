
-- Ferrett Legato Trap Fix v1.0
-- Forces razor gap between overlapping notes so monophonic VSTs retrigger
function main()
  local take = reaper.MIDIEditor_GetTake(reaper.MIDIEditor_GetActive())
  if not take then
    take = reaper.GetActiveTake(reaper.GetSelectedMediaItem(0,0))
  end
  if not take then return end
  reaper.Undo_BeginBlock()
  local _, notes = reaper.MIDI_CountEvts(take)
  local nt = {}
  for i=0, notes-1 do
    local _, sel, muted, s, e, ch, pitch, vel = reaper.MIDI_GetNote(take, i)
    table.insert(nt, {s=s, e=e, ch=ch, pitch=pitch, vel=vel, sel=sel, muted=muted})
  end
  table.sort(nt, function(a,b) return a.s < b.s end)
  for i=1, #nt-1 do
    if nt[i].e > nt[i+1].s then
      nt[i].e = nt[i+1].s - 10 -- 10 ticks gap, enough for retrigger
      if nt[i].e <= nt[i].s then nt[i].e = nt[i].s + 20 end
    end
  end
  -- rewrite
  for i=notes-1,0,-1 do reaper.MIDI_DeleteNote(take,i) end
  for _, n in ipairs(nt) do
    reaper.MIDI_InsertNote(take, n.sel, n.muted, n.s, n.e, n.ch, n.pitch, n.vel, true)
  end
  reaper.MIDI_Sort(take)
  reaper.Undo_EndBlock("Ferrett: Legato Trap Fix", -1)
end
main()
