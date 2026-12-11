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

-- 1. Probe for an existing Python interpreter
local home = os.getenv("HOME") or ""
local candidates = {
    home .. "/uvr-env-311/bin/python",
    home .. "/StemStudio/.venv/bin/python",
    home .. "/VoiceStudio/.venv/bin/python",
}
local py_bin = nil
for _, p in ipairs(candidates) do
    local f = io.open(p, "r")
    if f then
        f:close()
        py_bin = p
        break
    end
end
if not py_bin then
    local h = io.popen("command -v python3 2>/dev/null")
    if h then
        local found = h:read("*l")
        h:close()
        if found and found ~= "" then
            py_bin = found
        end
    end
end
if not py_bin then
    msg("No Python interpreter found.\nChecked uvr-env-311, StemStudio/.venv, VoiceStudio/.venv, and python3.")
    return
end

local function shell_quote(s)
    return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local raw_tmp = os.tmpname()
os.remove(raw_tmp)
local temp_script = raw_tmp .. "_run_uvr.command"

-- 2. Write the executable .command file for a visible Terminal
local file = io.open(temp_script, "w")
if not file then msg("Error: Could not save the command file.") return end

file:write("#!/bin/bash\n")
file:write("clear\n")
file:write("echo '===================================='\n")
file:write("echo '🚀 Booting UVR-ENV Master Pipeline...'\n")
file:write("echo '===================================='\n")
file:write(shell_quote(py_bin) .. " " .. shell_quote(py_script) .. " " .. shell_quote(file_path) .. "\n")
file:close()

-- 3. Execute
os.execute('/bin/chmod +x ' .. shell_quote(temp_script))
os.execute('/usr/bin/open ' .. shell_quote(temp_script))