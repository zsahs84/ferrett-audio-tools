-- UVR 4-Pass Trigger - DYNAMIC PATH FIX (UVR-ENV)
local function msg(s) reaper.ShowMessageBox(s, "UVR Pipeline", 0) end

local _, lua_file = reaper.get_action_context()
local script_dir = lua_file:match("(.*[/\\])")
local py_script = script_dir .. "auto_uvr.py"

local check_file = io.open(py_script, "r")
if check_file then
    check_file:close()
else
    msg("Missing Python Script!\n\nI am looking for:\n" .. py_script)
    return
end

local item = reaper.GetSelectedMediaItem(0, 0)
if not item then msg("Please select an audio item first.") return end

local take = reaper.GetActiveTake(item)
if not take then return end
local src = reaper.GetMediaItemTake_Source(take)
local file_path = reaper.GetMediaSourceFileName(src, "")

if file_path == "" then msg("Could not determine file path.") return end

-- 1. REQUIRES UVR5 (the `audio-separator` Python package) in a virtualenv.
--    EDIT THIS to point at your own venv's python — it will not run otherwise.
local py_bin = os.getenv("HOME") .. "/uvr-env-311/bin/python"
local temp_script = "/tmp/run_uvr_pipeline.command"

-- 2. Write the executable .command file for a visible Terminal
local file = io.open(temp_script, "w")
if not file then msg("Error: Could not save the command file.") return end

file:write("#!/bin/bash\n")
file:write("clear\n")
file:write("echo '===================================='\n")
file:write("echo '🚀 Booting UVR-ENV Master Pipeline...'\n")
file:write("echo '===================================='\n")
file:write('"' .. py_bin .. '" "' .. py_script .. '" "' .. file_path .. '"\n')
file:close()

-- 3. Execute
os.execute('/bin/chmod +x "' .. temp_script .. '"')
os.execute('/usr/bin/open "' .. temp_script .. '"')