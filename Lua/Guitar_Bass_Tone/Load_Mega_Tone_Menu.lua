-- Flow Cascading Tone Menu v9.5 (Cleaned Logic)
local home = os.getenv("HOME") or ""
local nam_rig_path = home .. "/Music/NAM_Rig/"
local preset_file = nam_rig_path .. "presets.txt"

-- 1. Read Database (with row validation + dedup)
local presets = {}
local warnings = {}
local seen = {}
local file = io.open(preset_file, "r")
if file then
    local line_num = 0
    for line in file:lines() do
        line_num = line_num + 1
        line = line:gsub("\r", "")
        if not line:match("^Type") and line:match("|") then
            local p_type, style, name, amp, ir, fx = line:match("([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|(.*)")
            if p_type and fx then
                local key = (p_type .. "|" .. style .. "|" .. name):lower()
                if seen[key] then
                    table.insert(warnings, "Line " .. line_num .. ": duplicate preset '" .. name .. "' skipped")
                else
                    seen[key] = true
                    table.insert(presets, {type=p_type, style=style, name=name, amp=amp, ir=ir, fx=fx})
                end
            else
                table.insert(warnings, "Line " .. line_num .. ": malformed row (expected 6 fields separated by '|'), skipped")
            end
        end
    end
    file:close()
else
    reaper.ShowMessageBox("Could not open preset file:\n" .. preset_file, "Flow Tone", 0)
    return
end

if #presets == 0 then
    reaper.ShowMessageBox("No valid presets found in:\n" .. preset_file, "Flow Tone", 0)
    return
end

if #warnings > 0 then
    reaper.ShowMessageBox(#warnings .. " row(s) skipped in presets.txt:\n\n" .. table.concat(warnings, "\n"), "Flow Tone - Preset Warnings", 0)
end

local track = reaper.GetSelectedTrack(0, 0)
if not track then reaper.ShowMessageBox("Please select a track first!", "Flow Tone", 0); return end

-- 2. Sort and Build Menu
table.sort(presets, function(a, b)
    if a.type == b.type then return a.style < b.style end
    return a.type < b.type
end)

local menu_str = ""
local last_type = ""
local last_style = ""
for i, p in ipairs(presets) do
    if p.type ~= last_type then
        if last_style ~= "" then menu_str = menu_str .. "<|" end 
        if last_type ~= "" then menu_str = menu_str .. "<|" end  
        menu_str = menu_str .. ">" .. p.type .. "|"
        last_type = p.type
        last_style = "" 
    end
    if p.style ~= last_style then
        if last_style ~= "" then menu_str = menu_str .. "<|" end 
        menu_str = menu_str .. ">" .. p.style .. "|"
        last_style = p.style
    end
    menu_str = menu_str .. p.name .. "|"
end
if last_style ~= "" then menu_str = menu_str .. "<|" end
if last_type ~= "" then menu_str = menu_str .. "<" end

gfx.init("Tone Selector", 0, 0, 0, 0, 0)
gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
local selection = gfx.showmenu(menu_str)
gfx.quit()
if selection == 0 then return end
local selected_preset = presets[selection]

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)

-- 3. Strip Existing FX
while reaper.TrackFX_GetCount(track) > 0 do reaper.TrackFX_Delete(track, 0) end

-- 4. Load Gateway (Only Once)
reaper.TrackFX_AddByName(track, "Gateway", false, -1)

-- 5. Inject Professional Mixing Chain
reaper.TrackFX_AddByName(track, "uaudio_ua_1176", false, -1)
reaper.TrackFX_AddByName(track, "TDR Nova", false, -1)
reaper.TrackFX_AddByName(track, "kHs Clipper", false, -1)

-- 6. Load Preset-Specific FX (Preserved)
for fx_name in (selected_preset.fx or ""):gmatch("([^,]+)") do
    fx_name = fx_name:match("^%s*(.-)%s*$")
    -- Prevent redundant EQ additions
    if fx_name ~= "" and fx_name ~= "none" and fx_name ~= "kHs 3-Band EQ" then 
        reaper.TrackFX_AddByName(track, fx_name, false, -1) 
    end
end

-- 7. Float Gateway UI (Locate the correct index)
local gw_idx = reaper.TrackFX_GetByName(track, "Gateway", false)
if gw_idx >= 0 then reaper.TrackFX_Show(track, gw_idx, 3) end

reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Load Flow Tone: " .. selected_preset.name, -1)

-- 8. Finder Pop (only for files that actually exist)
local missing = {}
local function reveal_if_exists(rel_path)
    local full = nam_rig_path .. rel_path
    local f = io.open(full, "r")
    if f then
        f:close()
        os.execute('open -R "' .. full .. '"')
    else
        table.insert(missing, rel_path)
    end
end
reveal_if_exists(selected_preset.amp)
reveal_if_exists(selected_preset.ir)
if #missing > 0 then
    reaper.ShowMessageBox("Preset '" .. selected_preset.name .. "' references missing file(s):\n\n" .. table.concat(missing, "\n"), "Flow Tone - File Warning", 0)
end