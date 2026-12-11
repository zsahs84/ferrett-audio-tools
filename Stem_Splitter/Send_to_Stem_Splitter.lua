-- Send the selected item's source file(s) to Stem Splitter.app.
-- Replaces Split-Audio.lua's Terminal + .command approach: the app shows the
-- pipeline menu, progress, and lets you drag the finished stems back in.
local paths = {}
for i = 0, reaper.CountSelectedMediaItems(0) - 1 do
    local take = reaper.GetActiveTake(reaper.GetSelectedMediaItem(0, i))
    if take and not reaper.TakeIsMIDI(take) then
        local f = reaper.GetMediaSourceFileName(reaper.GetMediaItemTake_Source(take), "")
        if f ~= "" then paths[#paths + 1] = '"' .. f:gsub('"', '\\"') .. '"' end
    end
end
if #paths == 0 then
    reaper.ShowMessageBox("Select one or more audio items first.", "Stem Splitter", 0)
    return
end
os.execute('/usr/bin/open -a "Stem Splitter" ' .. table.concat(paths, " "))
