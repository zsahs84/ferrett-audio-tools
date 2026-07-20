-- Fadr Chord Mapper & MIDI Generator v6.0 (PPQ Time-Fix & Audio Anchoring)
local function msg(s) reaper.ShowMessageBox(s, "Fadr Chord Mapper", 0) end

-- 1. EXTENSIVE CHORD DICTIONARY
local function parse_chord(chord_string)
    local s = chord_string:gsub('"', ''):gsub(' ', ''):gsub(':', ''):gsub('%(', ''):gsub('%)', '')
    local root_str, quality = s:match("^([A-G][b#]?)(.*)")
    if not root_str then return nil, nil end
    
    local roots = {
        C=0, ["C#"]=1, Db=1, D=2, ["D#"]=3, Eb=3, E=4, 
        F=5, ["F#"]=6, Gb=6, G=7, ["G#"]=8, Ab=8, 
        A=9, ["A#"]=10, Bb=10, B=11
    }
    local root_offset = roots[root_str]
    if not root_offset then return nil, nil end
    if quality == "" then quality = "maj" end 
    
    local qualities = {
        ["maj"] = {0,4,7}, ["M"] = {0,4,7}, 
        ["min"] = {0,3,7}, ["m"] = {0,3,7},
        ["dim"] = {0,3,6}, ["o"] = {0,3,6},
        ["aug"] = {0,4,8}, ["+"] = {0,4,8},
        ["sus2"]= {0,2,7}, ["sus4"]= {0,5,7}, ["sus"] = {0,5,7},
        ["7"]     = {0,4,7,10}, ["dom7"] = {0,4,7,10},
        ["maj7"]  = {0,4,7,11}, ["M7"]   = {0,4,7,11},
        ["min7"]  = {0,3,7,10}, ["m7"]   = {0,3,7,10},
        ["dim7"]  = {0,3,6,9},  ["o7"]   = {0,3,6,9},
        ["m7b5"]  = {0,3,6,10}, ["hdim7"]= {0,3,6,10},
        ["minmaj7"]={0,3,7,11}, ["mM7"]  = {0,3,7,11},
        ["6"]     = {0,4,7,9},  ["maj6"] = {0,4,7,9},
        ["m6"]    = {0,3,7,9},  ["min6"] = {0,3,7,9},
        ["add9"]  = {0,4,7,14}, ["add2"] = {0,2,4,7},
        ["9"]     = {0,4,7,10,14}, ["maj9"]  = {0,4,7,11,14},
        ["m9"]    = {0,3,7,10,14}, ["min9"]  = {0,3,7,10,14},
        ["11"]    = {0,4,7,10,14,17}, ["m11"]   = {0,3,7,10,14,17},
        ["13"]    = {0,4,7,10,14,21}, ["maj13"] = {0,4,7,11,14,21}
    }
    
    local intervals = qualities[quality] or {0, 4, 7}
    return root_offset, intervals
end

-- 2. SMART SELECTION 
local item = reaper.GetSelectedMediaItem(0, 0)
if not item then 
    local tr = reaper.GetSelectedTrack(0, 0)
    if tr then item = reaper.GetTrackMediaItem(tr, 0) end
end
if not item then msg("Please select the Master Audio Track or the Audio File itself!"); return end

-- 3. SMART PATH ANCHORING
local take = reaper.GetActiveTake(item)
local src = reaper.GetMediaItemTake_Source(take)
local master_file = reaper.GetMediaSourceFileName(src, "")
local path = master_file:match("(.+)[/\\]")
local slash = master_file:match(".*([/\\])")
local root_dir = path .. slash
local item_start_pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")

-- 4. SEARCH FOR CSV
local csv_path = nil

local j = 0
local subdir = reaper.EnumerateSubdirectories(root_dir, j)
while subdir do
    local sub_path = root_dir .. subdir .. slash
    if sub_path:lower():find("fadr%.com") or sub_path:lower():find("midi") then
        local k = 0
        local sp = reaper.EnumerateFiles(sub_path, k)
        while sp do
            if sp:lower():match("%.csv$") then 
                csv_path = sub_path .. sp
                break 
            end
            k = k + 1; sp = reaper.EnumerateFiles(sub_path, k)
        end
    end
    if csv_path then break end
    j = j + 1; subdir = reaper.EnumerateSubdirectories(root_dir, j)
end

if not csv_path then
    local i = 0
    local p = reaper.EnumerateFiles(root_dir, i)
    while p do
        if p:lower():match("%.csv$") then csv_path = root_dir .. p; break end
        i = i + 1; p = reaper.EnumerateFiles(root_dir, i)
    end
end

if not csv_path then msg("Could not find a .csv file in the audio folder or subfolders."); return end

local file = io.open(csv_path, "r")
if not file then msg("Could not open CSV file."); return end

-- 5. LOCATE OR CREATE THE MUTED "Chords/Textures" TARGET TRACK
local synth_track = nil
for idx=0, reaper.CountTracks(0)-1 do
    local tr = reaper.GetTrack(0, idx)
    local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    if name:lower() == "chords/textures" then synth_track = tr; break end
end
if not synth_track then
    local idx = reaper.CountTracks(0)
    reaper.InsertTrackAtIndex(idx, true)
    synth_track = reaper.GetTrack(0, idx)
    reaper.GetSetMediaTrackInfo_String(synth_track, "P_NAME", "Chords/Textures", true)
    reaper.SetTrackColor(synth_track, reaper.ColorToNative(70,70,70))
end
-- Reference-only track: detected chords are approximate, never meant to sound in the mix
reaper.SetMediaTrackInfo_Value(synth_track, "B_MUTE", 1)

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)

local chords_mapped = 0

-- 6. UNIVERSAL CSV READER & EXACT MIDI TICK TRANSLATOR
for line in file:lines() do
    line = line:gsub('"', '')
    
    local parts = {}
    for val in line:gmatch("([^,]+)") do 
        table.insert(parts, val:match("^%s*(.-)%s*$")) 
    end
    
    if #parts >= 3 and parts[1]:lower() ~= "chord" then
        local raw_chord = parts[1]
        local fadr_start_t = tonumber(parts[2])
        local fadr_end_t = tonumber(parts[3])
        
        if fadr_start_t and fadr_end_t and raw_chord then
            local root_offset, intervals = parse_chord(raw_chord)
            
            if root_offset and intervals then
                -- Anchor the Fadr times to exactly where the audio clip sits in REAPER
                local abs_start = item_start_pos + fadr_start_t
                local abs_end = item_start_pos + fadr_end_t

                local label = raw_chord:gsub(':', '')
                reaper.AddProjectMarker(0, false, abs_start, 0, label, 0)
                
                local new_item = reaper.CreateNewMIDIItemInProj(synth_track, abs_start, abs_end)
                local new_take = reaper.GetActiveTake(new_item)
                
                -- Convert Seconds to exact MIDI Ticks (PPQ)
                local start_ppq = reaper.MIDI_GetPPQPosFromProjTime(new_take, abs_start)
                local end_ppq = reaper.MIDI_GetPPQPosFromProjTime(new_take, abs_end)
                
                local base_note = 48 + root_offset 
                
                for _, semitone in ipairs(intervals) do
                    reaper.MIDI_InsertNote(new_take, false, false, start_ppq, end_ppq, 0, base_note + semitone, 100, false)
                end
                reaper.MIDI_Sort(new_take)
                chords_mapped = chords_mapped + 1
            end
        end
    end
end

file:close()
reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Import Pro Chords & MIDI", -1)
reaper.UpdateArrange()

if chords_mapped > 0 then
    msg("Success! " .. chords_mapped .. " chords parsed and exact MIDI notes generated on the Synth Bus.")
else
    msg("Error: Found the CSV file, but could not read the timestamps. Check the format.")
end