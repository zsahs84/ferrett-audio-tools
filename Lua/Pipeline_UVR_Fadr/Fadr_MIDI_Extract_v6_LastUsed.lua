-- Fadr MIDI Extract v9.7 (Auto-Glue + VSTi Arsenal)
local function msg(s) reaper.ShowMessageBox(s, "Fadr Extractor", 0) end

-- Key lives outside the repo entirely (~/.fadr_api_key, chmod 600) so it can
-- never end up in the public "Music Scripts and Tools" GitHub repo.
local key_file = os.getenv("HOME") .. "/.fadr_api_key"
local kf = io.open(key_file, "r")
if not kf then
    msg("Missing Fadr API key file:\n" .. key_file .. "\n\nCreate it with your Fadr bearer token (single line, no quotes).")
    return
end
local API_KEY = kf:read("*l")
kf:close()
if not API_KEY or API_KEY == "" then
    msg("Fadr API key file is empty:\n" .. key_file)
    return
end

-- EDIT THESE TWO to match your machine — this will not run otherwise.
--   py_bin     any python3 with the `requests` package available
--   py_script  fadr_cloud.py from this repo
-- Also needs a Fadr account: put your API key in ~/.fadr_api_key (chmod 600).
local py_bin = "/Library/Frameworks/Python.framework/Versions/3.11/bin/python3"
local py_script = os.getenv("HOME") .. "/Documents/Music Scripts and Tools/fadr_cloud.py"

local item = reaper.GetSelectedMediaItem(0, 0)
if not item then msg("Please select an audio item first!"); return end

-- 1. AUTO-GLUE FAILSAFE
reaper.Main_OnCommand(41588, 0) 

item = reaper.GetSelectedMediaItem(0, 0)
if not item then return end

-- 2. CAPTURE PRECISE SOURCE DATA
local source_start = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
local source_len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
local take = reaper.GetActiveTake(item)
local src = reaper.GetMediaItemTake_Source(take)
local fn = reaper.GetMediaSourceFileName(src, "")

if fn == "" then msg("Could not locate glued source file."); return end

local out_dir = reaper.GetProjectPath("")
if out_dir == "" then out_dir = os.getenv("HOME") .. "/Downloads" end
local mid_file = out_dir .. "/fadr_" .. os.time() .. ".mid"
local status_file = os.getenv("HOME") .. "/fadr_status.txt"

-- 3. UPDATED VSTI LIST (Exact Names for REAPER to recognize)
local plugins = {
    "SSDSampler5", 
    "Sitala", 
    "ABPL2", 
    "VB-DANDY", 
    "AGML2", 
    "Kontakt 8", 
    "Vital", 
    "Surge XT", 
    "SINE Player", 
    "uaudio_polymax", 
    "NeuralAmpModeler", 
    "Cancel"
}
local plugin_name = nil
local state = 0 

-- Expanded GUI window to fit the new list
gfx.init("Fadr S3 Pipeline", 300, 400, 0, 200, 200)

local function main_loop()
    local c = gfx.getchar()
    if c == 27 or c == -1 then gfx.quit(); return end

    gfx.set(0.12, 0.12, 0.15, 1); gfx.rect(0, 0, 360, 420, 1)

    if state == 0 then
        gfx.set(0.9, 0.9, 0.9, 1); gfx.x=20; gfx.y=10; gfx.drawstr("Select destination plugin:")
        
        for i, p_name in ipairs(plugins) do
            local btn_y = 35 + ((i - 1) * 28)
            local is_hover = gfx.mouse_y > btn_y and gfx.mouse_y < btn_y + 22 and gfx.mouse_x > 20 and gfx.mouse_x < 280
            if is_hover then
                gfx.set(0.4, 0.6, 0.8, 1)
                if gfx.mouse_cap & 1 == 1 then
                    if p_name == "Cancel" then gfx.quit(); return end
                    plugin_name = p_name
                    local f = io.open(status_file, "w"); f:write("Initializing Python Engine..."); f:close()
                    local cmd = string.format('nohup "%s" "%s" "%s" "%s" "%s" "%s" > /dev/null 2>&1 &', py_bin, py_script, API_KEY, fn, mid_file, status_file)
                    os.execute(cmd)
                    state = 1
                end
            else
                if p_name == "Cancel" then gfx.set(0.3, 0.2, 0.2, 1) else gfx.set(0.25, 0.35, 0.5, 1) end
            end
            gfx.rect(20, btn_y, 260, 22, 1)
            gfx.set(1, 1, 1, 1); gfx.x=30; gfx.y=btn_y+5; gfx.drawstr(p_name)
        end
    elseif state == 1 then
        local current_status = "Waiting for Python..."
        local sf = io.open(status_file, "r")
        if sf then current_status = sf:read("*a"); sf:close() end
        
        if current_status:find("ERROR") then msg("Pipeline Failed:\n\n" .. current_status); gfx.quit(); return end
        
        if current_status == "DONE" then
            gfx.quit()
            reaper.Undo_BeginBlock()
            reaper.PreventUIRefresh(1)
            
            reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
            local tr = reaper.GetTrack(0, reaper.CountTracks(0) - 1)
            reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "Fadr - " .. plugin_name, true)
            
            reaper.SetOnlyTrackSelected(tr)
            reaper.SetEditCurPos(source_start, false, false)
            reaper.InsertMedia(mid_file, 0)
            
            local new_item = reaper.GetSelectedMediaItem(0, 0)
            if new_item then
                reaper.SetMediaItemInfo_Value(new_item, "D_POSITION", source_start) 
                reaper.SetMediaItemInfo_Value(new_item, "D_LENGTH", source_len)     
                reaper.SetMediaItemInfo_Value(new_item, "B_LOOP", 0)                
            end
            
            local fx = reaper.TrackFX_AddByName(tr, plugin_name, false, -1)
            if fx >= 0 then reaper.TrackFX_Show(tr, fx, 3) end
            reaper.SetMediaItemInfo_Value(item, "B_MUTE", 1)
            
            reaper.PreventUIRefresh(-1)
            reaper.Undo_EndBlock("Fadr S3 Import", -1)
            reaper.UpdateArrange()
            
            msg("Success! Auto-glued, extracted, and locked to the verse.")
            os.remove(status_file)
            return
        end
        gfx.set(0.8, 0.8, 0.2, 1); gfx.x=20; gfx.y=30; gfx.drawstr("Current State:")
        gfx.set(0.9, 0.9, 0.9, 1); gfx.x=20; gfx.y=60; gfx.drawstr(current_status)
    end
    gfx.update()
    reaper.defer(main_loop)
end
main_loop()