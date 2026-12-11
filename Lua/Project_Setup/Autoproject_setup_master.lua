-- Flow Ultimate Automator v18 (Gateway Integration & Strict BS-Roformer)
local function msg(s) reaper.ShowMessageBox(s, "Flow Ultimate", 0) end

local item = reaper.GetSelectedMediaItem(0, 0)
if not item then msg("Please select your master audio item first!"); return end

-- Mute the original master track
local master_track = reaper.GetMediaItem_Track(item)
reaper.SetMediaTrackInfo_Value(master_track, "B_MUTE", 1)

local start_pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
local take = reaper.GetActiveTake(item)
local src = reaper.GetMediaItemTake_Source(take)
local master_file = reaper.GetMediaSourceFileName(src, "")

-- 1. BUILD SEARCH PATHS - genuinely recursive, not just one level deep.
-- The real on-disk layout nests several levels below the song root, e.g.:
--   <song>/Stems/UVR/                      <- UVR-Separator output (2 levels down)
--   <song>/Stems/UVR/htdemucs_6s/<name>/   <- Demucs 6-stem split (3 levels down)
-- A single-level scan misses all of it.
local path = master_file:match("(.+)[/\\]")
local slash = master_file:match(".*([/\\])")
local root_dir = path .. slash

local dirs = {}
local seen_dirs = {}
local MAX_SCAN_DEPTH = 8

local function scan_dir_recursive(dir_no_slash, depth)
    if depth > MAX_SCAN_DEPTH then return end
    local dir_with_slash = dir_no_slash .. slash
    if seen_dirs[dir_with_slash] then return end
    seen_dirs[dir_with_slash] = true
    table.insert(dirs, dir_with_slash)

    local i = 0
    local subdir = reaper.EnumerateSubdirectories(dir_no_slash, i)
    while subdir do
        scan_dir_recursive(dir_no_slash .. slash .. subdir, depth + 1)
        i = i + 1
        subdir = reaper.EnumerateSubdirectories(dir_no_slash, i)
    end
end

scan_dir_recursive(path, 0)

-- 2. SORT FILES INTO UVR vs FADR
local fadr_files = {}
local uvr_files = {}

for _, d in ipairs(dirs) do
    local j = 0
    local f = reaper.EnumerateFiles(d, j)
    while f do
        if f:lower():match("%.wav$") then
            local full = d .. f
            if full:lower():find("fadr") then
                table.insert(fadr_files, full)
            else
                table.insert(uvr_files, full)
            end
        end
        j = j + 1
        f = reaper.EnumerateFiles(d, j)
    end
end

-- 3. STRICT PRIORITY MATCHING
local function find_in(file_list, ...)
    local keywords = {...}
    for _, kw in ipairs(keywords) do
        for _, full_path in ipairs(file_list) do
            local filename = full_path:match("([^/\\]+)$"):lower()
            if filename:find(kw:lower(), 1, true) then
                return full_path
            end
        end
    end
    return nil
end

-- Like find_in, but requires ALL keywords present in the same filename.
-- Needed for the deverb pass: "(no reverb)" alone would also match a deverbed
-- snare/other stem, since UVR-DeEcho-DeReverb runs on more than just vocals.
local function find_in_all(file_list, ...)
    local keywords = {...}
    for _, full_path in ipairs(file_list) do
        local filename = full_path:match("([^/\\]+)$"):lower()
        local all_match = true
        for _, kw in ipairs(keywords) do
            if not filename:find(kw:lower(), 1, true) then all_match = false; break end
        end
        if all_match then return full_path end
    end
    return nil
end

-- Matches a bare Demucs-style stem filename (e.g. "bass.wav") - these names are
-- too generic for find_in's plain substring match, so this also requires
-- "htdemucs" to appear in the path before it counts as a real match.
local function find_htdemucs_stem(file_list, stem_filename)
    for _, full_path in ipairs(file_list) do
        local filename = full_path:match("([^/\\]+)$"):lower()
        if filename == stem_filename:lower() and full_path:lower():find("htdemucs", 1, true) then
            return full_path
        end
    end
    return nil
end

-- 4. MAP MAIN STUDIO STEMS
local main_stems = {
    vox_lead  = find_in_all(uvr_files, "(vocals)", "(no reverb)")
             or find_in(uvr_files, "(vocals)_model_bs_roformer", "(vocals)_melband", "(vocals)")
             or find_in(fadr_files, "vocals-lead", "vocals - "),
    vox_back  = find_in(uvr_files, "(backing)"),
    bass      = find_in(uvr_files, "(bass)") or find_in(fadr_files, "bass - ") or find_htdemucs_stem(uvr_files, "bass.wav"),
    synth     = find_in(uvr_files, "(synth)", "(melodics)") or find_in(fadr_files, "melodics", "synth"),
    piano     = find_in(uvr_files, "(piano)") or find_in(fadr_files, "piano - ", "keys - ") or find_htdemucs_stem(uvr_files, "piano.wav"),
    guitar    = find_in(uvr_files, "(guitar)") or find_in(fadr_files, "electric - ", "acoustic - ", "guitar - ") or find_htdemucs_stem(uvr_files, "guitar.wav"),
    other     = find_in(uvr_files, "(other)") or find_in(fadr_files, "wind - ", "strings - ", "other - ") or find_htdemucs_stem(uvr_files, "other.wav"),
    kick      = find_in(uvr_files, "(kick)") or find_in(fadr_files, "kick - "),
    snare     = find_in_all(uvr_files, "(snare)", "(no reverb)")
             or find_in(uvr_files, "(snare)")
             or find_in(fadr_files, "snare - "),
    toms      = find_in(uvr_files, "(toms)", "(tom)"),
    hh        = find_in(uvr_files, "(hh)"),
    ride      = find_in(uvr_files, "(ride)"),
    crash     = find_in(uvr_files, "(crash)"),
    -- Whole-kit fallback, only used if none of the granular pieces above are found
    drums_full = find_in(uvr_files, "(drums)") or find_htdemucs_stem(uvr_files, "drums.wav") or find_in(fadr_files, "drums - "),
}

local function new_track(name, color, depth, file, vol, pan)
    local idx = reaper.CountTracks(0)
    reaper.InsertTrackAtIndex(idx, true)
    local tr = reaper.GetTrack(0, idx)
    reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", name, true)
    if color then reaper.SetTrackColor(tr, color) end
    reaper.SetMediaTrackInfo_Value(tr, "I_FOLDERDEPTH", depth)
    reaper.SetMediaTrackInfo_Value(tr, "D_VOL", 10^(vol/20))
    reaper.SetMediaTrackInfo_Value(tr, "D_PAN", pan)
    
    if file then
        reaper.SetOnlyTrackSelected(tr)
        reaper.SetEditCurPos(start_pos, false, false)
        reaper.InsertMedia(file, 0)
    end
    return tr
end

local function add_fx(track, name)
    return reaper.TrackFX_AddByName(track, name, false, -1)
end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)

-- ==========================================
-- 0. MASTER BUS CHAIN
-- ==========================================
local master_tr = reaper.GetMasterTrack(0)
add_fx(master_tr, "CHOWTapeModel")
add_fx(master_tr, "TDR Kotelnikov")
add_fx(master_tr, "Drawmer S73")
add_fx(master_tr, "kHs Limiter")

-- ==========================================
-- 1. FX RETURNS
-- ==========================================
local fx_bus = new_track("FX RETURNS", reaper.ColorToNative(150,50,50), 1, nil, 0.0, 0.0)
local tape_echo = new_track("Tape Echo", reaper.ColorToNative(180,60,60), 0, nil, -5.0, 0.0)
add_fx(tape_echo, "uaudio_galaxy_tape_echo")
local pure_plate = new_track("Pure Plate", reaper.ColorToNative(180,60,60), -1, nil, -5.0, 0.0)
add_fx(pure_plate, "uaudio_pure_plate")

-- ==========================================
-- 2. MAIN VOX BUS
-- ==========================================
local main_vox_bus = new_track("MAIN VOX BUS", reaper.ColorToNative(220,40,60), 1, nil, 0.0, 0.0)
add_fx(main_vox_bus, "TDR Kotelnikov") 
add_fx(main_vox_bus, "CHOWTapeModel")

local pro_vox = new_track("Pro Vocal", reaper.ColorToNative(240,80,100), 0, main_stems.vox_lead, 0.0, 0.0)
add_fx(pro_vox, "TDR Nova")
add_fx(pro_vox, "uaudio_ua_1176")
add_fx(pro_vox, "uaudio_teletronix_la-2a_tc")
add_fx(pro_vox, "Auburn Sounds Graillon 3")

local trash_vox = new_track("Trash Vocal", reaper.ColorToNative(200,40,60), -1, main_stems.vox_lead, -8.0, 0.0)
add_fx(trash_vox, "kHs Bitcrush")
add_fx(trash_vox, "uaudio_610_b") 
add_fx(trash_vox, "Saturation Knob")

-- ==========================================
-- 3. BACKING VOX BUS
-- ==========================================
local back_vox_bus = new_track("BACKING VOX BUS", reaper.ColorToNative(200,80,120), 1, nil, -2.0, 0.0)
add_fx(back_vox_bus, "TDR Kotelnikov") 

local overdub_vox = new_track("Overdubs (Record Here)", reaper.ColorToNative(220,100,140), 0, main_stems.vox_back, -3.0, 0.6)
add_fx(overdub_vox, "TDR Nova")
add_fx(overdub_vox, "uaudio_ua_1176")
add_fx(overdub_vox, "kHs Chorus")

local adlib_vox = new_track("Ad Libs (Record Here)", reaper.ColorToNative(220,100,140), -1, main_stems.vox_back, -4.0, -0.6)
add_fx(adlib_vox, "uaudio_ua_1176")
add_fx(adlib_vox, "ValhallaSupermassive")

-- ==========================================
-- 4. SYNTH BUS
-- ==========================================
local synth_bus = new_track("SYNTH BUS", reaper.ColorToNative(180,100,220), 1, nil, 0.0, 0.0)
add_fx(synth_bus, "TDR Kotelnikov")
add_fx(synth_bus, "Drawmer S73") 

local synth_1 = new_track("Synth Layer 1", reaper.ColorToNative(200,120,240), 0, main_stems.synth, -3.0, -0.3)
add_fx(synth_1, "CHOWTapeModel")

local synth_2 = new_track("Synth Layer 2", reaper.ColorToNative(200,120,240), -1, main_stems.synth, -3.0, 0.3)
add_fx(synth_2, "kHs Chorus")

-- ==========================================
-- 5. STANDALONE INSTRUMENTS
-- ==========================================
local piano_tr = new_track("Piano / Keys", reaper.ColorToNative(200,180,240), 0, main_stems.piano, -2.0, 0.0)
add_fx(piano_tr, "uaudio_teletronix_la-2a_tc")

local gtr_bus = new_track("GUITAR BUS", reaper.ColorToNative(220,180,40), 1, nil, 0.0, 0.0)
add_fx(gtr_bus, "TDR Kotelnikov") 

local gtr_tr = new_track("Guitar", reaper.ColorToNative(240,200,60), -1, main_stems.guitar, -2.0, 0.0)
add_fx(gtr_tr, "kHs 3-Band EQ")
add_fx(gtr_tr, "Gateway") -- Replaced NAM & NadIR with Gateway

local other_tr = new_track("Other (Horns/Wind)", reaper.ColorToNative(150,200,100), 0, main_stems.other, -3.0, 0.0)
add_fx(other_tr, "TDR Nova")

-- ==========================================
-- 6. BASS BUS
-- ==========================================
local bass_bus = new_track("BASS BUS", reaper.ColorToNative(40,180,100), 1, nil, 0.0, 0.0)
add_fx(bass_bus, "TDR Kotelnikov")
add_fx(bass_bus, "kHs Clipper") 

local sub_bass = new_track("Sub Bass", reaper.ColorToNative(60,200,120), 0, main_stems.bass, -2.0, 0.0)
add_fx(sub_bass, "uaudio_little_labs_vog") 
add_fx(sub_bass, "kHs 3-Band EQ") 
add_fx(sub_bass, "uaudio_teletronix_la-2a_tc") 

local dirt_bass = new_track("Dirt Bass", reaper.ColorToNative(60,200,120), -1, main_stems.bass, -6.0, 0.0)
add_fx(dirt_bass, "kHs 3-Band EQ") 
add_fx(dirt_bass, "Gateway") -- Replaced NAM & NadIR with Gateway

-- ==========================================
-- 7. DRUM BUS
-- ==========================================
local drum_bus = new_track("DRUM BUS", reaper.ColorToNative(40,120,220), 1, nil, 0.0, 0.0)
add_fx(drum_bus, "CHOWTapeModel") 
add_fx(drum_bus, "TDR Kotelnikov") 
add_fx(drum_bus, "kHs Clipper") 

local kick_tr = new_track("Kick", reaper.ColorToNative(80,140,240), 0, main_stems.kick, -2.0, 0.0)
add_fx(kick_tr, "TDR Nova")
add_fx(kick_tr, "uaudio_ua_1176")

local snare_tr = new_track("Snare", reaper.ColorToNative(80,140,240), 0, main_stems.snare, -2.0, 0.0)
add_fx(snare_tr, "TDR Nova")
add_fx(snare_tr, "uaudio_ua_1176")

local toms_tr = new_track("Toms", reaper.ColorToNative(90,150,250), 0, main_stems.toms, -4.0, 0.0)
add_fx(toms_tr, "TDR Nova")
add_fx(toms_tr, "uaudio_ua_1176")

local hh_tr = new_track("Hi-Hat", reaper.ColorToNative(100,160,255), 0, main_stems.hh, -8.0, -0.4)
add_fx(hh_tr, "kHs 3-Band EQ")
add_fx(hh_tr, "Tape Cassette 2") 

local ride_tr = new_track("Ride", reaper.ColorToNative(100,160,255), 0, main_stems.ride, -8.0, 0.4)
add_fx(ride_tr, "TDR Nova")
add_fx(ride_tr, "uaudio_teletronix_la-2a_tc") 

local crash_tr = new_track("Crash", reaper.ColorToNative(100,160,255), -1, main_stems.crash, -6.0, 0.0)
add_fx(crash_tr, "kHs 3-Band EQ")
add_fx(crash_tr, "kHs Clipper")

-- Fallback: only add a combined "Drums (Full Kit)" track if none of the
-- granular kick/snare/toms/hh/ride/crash pieces above were actually found -
-- otherwise this would just duplicate the audio already on those tracks.
local has_granular_drums = main_stems.kick or main_stems.snare or main_stems.toms or main_stems.hh or main_stems.ride or main_stems.crash
if not has_granular_drums and main_stems.drums_full then
    local drums_full_tr = new_track("Drums (Full Kit)", reaper.ColorToNative(80,140,240), 0, main_stems.drums_full, -2.0, 0.0)
    add_fx(drums_full_tr, "TDR Nova")
    add_fx(drums_full_tr, "uaudio_ua_1176")
end

-- ==========================================
-- 8. THE FADR ARCHIVE (MUTED)
-- ==========================================
if #fadr_files > 0 then
    local fadr_folder = new_track("FADR ARCHIVE (MUTED)", reaper.ColorToNative(70,70,70), 1, nil, 0.0, 0.0)
    reaper.SetMediaTrackInfo_Value(fadr_folder, "B_MUTE", 1) 
    
    for i, f_path in ipairs(fadr_files) do
        local f_name = f_path:match("([^/\\]+)%.wav$") or "Fadr Stem"
        local depth = 0
        if i == #fadr_files then depth = -1 end 
        
        new_track("Fadr: " .. f_name, reaper.ColorToNative(90,90,90), depth, f_path, 0.0, 0.0)
    end
end

reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Auto Project Routing Setup v18", -1)
reaper.UpdateArrange()

msg("Full Studio Routed! Gateway active, BS-Roformer engaged.")