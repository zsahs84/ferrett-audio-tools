
-- Ferrett Fadr+ Organizer v1
-- Takes Fadr+ export folder with stems, midi, csv, organizes into REAPER
function main()
  reaper.Undo_BeginBlock()
  local proj = reaper.GetProjectPath("")
  local i=0
  while true do
    local f = reaper.EnumerateFiles(proj, i)
    if not f then break end
    if f:match("fadr") or f:match("FADR") then
      -- found folder logic placeholder
    end
    i=i+1
  end
  -- create tracks for each expected stem
  local stems = {"fadr_drums","fadr_bass","fadr_keys","fadr_vocals","fadr_other"}
  for _, s in ipairs(stems) do
    local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
    reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", s:upper(), true)
  end
  reaper.ShowMessageBox("Fadr+ stems tracks created.\nDrag fadr_bass.wav etc into them.\nThen run Fadr CSV to Markers script for chords.","Fadr Organizer",0)
  reaper.Undo_EndBlock("Ferrett: Fadr Organizer", -1)
end
main()
