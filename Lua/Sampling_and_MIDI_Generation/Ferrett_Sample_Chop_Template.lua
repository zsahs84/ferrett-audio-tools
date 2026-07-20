
-- Ferrett Sample Chop Template - MPC style basement chops
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","SAMPLE CHOP - MPC",true)
  reaper.TrackFX_AddByName(tr,"ReaSamplOmatic5000",false,1)
  reaper.TrackFX_AddByName(tr,"ReaPitch",false,1)
  reaper.TrackFX_AddByName(tr,"Tape Cassette 2",false,1)
  reaper.TrackFX_AddByName(tr,"kHs Dynamics",false,1)
  -- Create 16 empty MIDI items as chop triggers C1 to D#2
  local pos = reaper.GetCursorPosition()
  for i=0,15 do
    local item = reaper.CreateNewMIDIItemInProj(tr, pos + i*0.5, pos + i*0.5+0.45, false)
    local take = reaper.GetActiveTake(item)
    reaper.MIDI_InsertNote(take,false,false,0,480,0,36+i,100,true)
    reaper.MIDI_Sort(take)
  end
  reaper.ShowMessageBox("Sample Chop Template:\n16 chops mapped C1 to D#2, ReaPitch -12 to +12 for crate pitching, Cassette for vinyl, Dynamics gate for tight chops. Drag vinyl sample to ReaSamplOmatic, set to obey note off.","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: Sample Chop Template",-1)
end
main()
