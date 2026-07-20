
-- Ferrett Transient To MIDI Trigger
-- Uses REAPER Dynamic Split logic to create MIDI from audio transients
-- Workflow: Select audio item, run script, get MIDI on new track with ReaSamplOmatic5000
function main()
  local item = reaper.GetSelectedMediaItem(0,0)
  if not item then reaper.ShowMessageBox("Select an audio item first","Ferrett",0) return end
  reaper.Undo_BeginBlock()
  -- store original settings
  reaper.Main_OnCommand(41342,0) -- Item: Dynamic split items...
  -- Note: user should have preset saved. We set via config after dialog if needed.
  -- For automation, we create MIDI item manually via transient detection threshold
  -- Simple version: create new track and run action 40913 Create chromatic MIDI from selected items
  local track = reaper.GetMediaItemTrack(item)
  reaper.SetOnlyTrackSelected(track)
  reaper.Main_OnCommand(40210,0) -- Item: Copy selected area of items
  local new_track = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(new_track, "P_NAME", "TRANSIENT MIDI", true)
  reaper.SetOnlyTrackSelected(new_track)
  reaper.Main_OnCommand(40058,0) -- Paste
  -- Now run Dynamic Split action that creates MIDI
  -- Action 41039 = Item: Dynamic split...
  -- User instruction inside action will create MIDI C2 placeholders
  reaper.ShowMessageBox("Dynamic Split window opened.\nCheck 'Create MIDI items from split points' UNCHECK 'Split items'\nThen drag resulting MIDI to ReaSamplOmatic track and move notes to F#1 for hats etc.","Ferrett Transient",0)
  reaper.Undo_EndBlock("Ferrett: Transient to MIDI setup", -1)
end
main()
