
-- Ferrett Fadr CSV to Markers and Synth Chords v2.1
-- Reads project folder for Fadr CSV: start_sec, end_sec, chord_name
-- Creates markers and MIDI blocks on track named SYNTH BUS
-- Auto finds audio item if track clicked
function parse_chord(name)
  -- very small parser for minor, major, m7, dim
  local map = {C=0, ["C#"]=1, D=2, ["D#"]=3, E=4, F=5, ["F#"]=6, G=7, ["G#"]=8, A=9, ["A#"]=10, B=11}
  local root_s, quality = name:match("^([A-G]#?)(.*)")
  if not root_s then return {0,3,7} end
  local root = map[root_s] or 0
  local base = 48 + root -- C3 = 48
  if quality:find("m") and not quality:find("maj") then
    if quality:find("7") then return {base, base+3, base+7, base+10}
    else return {base, base+3, base+7} end
  else
    if quality:find("7") then return {base, base+4, base+7, base+10}
    else return {base, base+4, base+7} end
  end
end

function main()
  reaper.Undo_BeginBlock()
  local proj_path = reaper.GetProjectPath("")
  local csv_path = nil
  -- find first csv containing chord in name or any csv
  local i=0
  while true do
    local f = reaper.EnumerateFiles(proj_path, i)
    if not f then break end
    if f:lower():match("%.csv$") then csv_path = proj_path .. "/" .. f; break end
    i=i+1
  end
  if not csv_path then reaper.ShowMessageBox("No CSV found in project folder","Ferrett",0) return end
  local synth_track = nil
  for t=0, reaper.CountTracks(0)-1 do
    local tr = reaper.GetTrack(0,t)
    local _, name = reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","",false)
    if name:upper():find("SYNTH BUS") then synth_track = tr; break end
  end
  if not synth_track then
    synth_track = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
    reaper.GetSetMediaTrackInfo_String(synth_track,"P_NAME","SYNTH BUS",true)
  end
  local file = io.open(csv_path,"r")
  if not file then return end
  for line in file:lines() do
    local s,e,chord = line:match("([^,]+),([^,]+),([^,]+)")
    if s and e and chord then
      local start_t = tonumber(s); local end_t = tonumber(e)
      if start_t then
        reaper.AddProjectMarker2(0, false, start_t, 0, chord:gsub("%s+",""), -1, 0)
        local notes = parse_chord(chord)
        local item = reaper.CreateNewMIDIItemInProj(synth_track, start_t, tonumber(e) or start_t+2, false)
        local take = reaper.GetActiveTake(item)
        for _, p in ipairs(notes) do
          reaper.MIDI_InsertNote(take, false,false, 0, 960*2, 0, p, 90, true)
        end
        reaper.MIDI_Sort(take)
      end
    end
  end
  file:close()
  reaper.Undo_EndBlock("Ferrett: Fadr CSV to Markers and Chords", -1)
end
main()
