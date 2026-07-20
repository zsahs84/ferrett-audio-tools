
-- Ferrett Google Flow Music Importer v1
-- Import stereo export from Flow, auto create stem folders, set tempo from Fadr
function main()
  reaper.Undo_BeginBlock()
  local ret, file = reaper.GetUserFileNameForRead("", "Select Google Flow WAV/MP3", "")
  if not ret then return end
  local track = reaper.InsertTrackAtIndex(0, true)
  reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "FLOW ORIGINAL", true)
  reaper.InsertMedia(file, 0)
  -- Create folders for triage
  local folders = {"FLOW STEMS","RERECORD","MIDI REPLACE","KEEP AUDIO"}
  for i, name in ipairs(folders) do
    local t = reaper.InsertTrackAtIndex(i, true)
    reaper.GetSetMediaTrackInfo_String(t, "P_NAME", name, true)
    if i==1 then reaper.SetMediaTrackInfo_Value(t, "I_FOLDERDEPTH", 1) end
  end
  local endcap = reaper.InsertTrackAtIndex(#folders+1, true)
  reaper.SetMediaTrackInfo_Value(endcap, "I_FOLDERDEPTH", -1)
  reaper.ShowMessageBox("Flow file imported to track 1.\nNext: Run UVR5 outside REAPER, then Fadr+ CSV import.\nTip: Keep Flow original muted as reference A/B.","Ferrett Flow",0)
  reaper.Undo_EndBlock("Ferrett: Import Google Flow", -1)
end
main()
