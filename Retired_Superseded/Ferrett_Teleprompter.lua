
-- Ferrett Teleprompter v2 - Reads project markers as lyrics
-- Shows on-screen lyrics synced loosely to play cursor
local function get_lyrics()
  local _, num_markers = reaper.CountProjectMarkers(0)
  local t = {}
  for i=0, num_markers-1 do
    local _, isrgn, pos, rgnend, name, idx = reaper.EnumProjectMarkers(i)
    if not isrgn then table.insert(t, {pos=pos, name=name}) end
  end
  table.sort(t, function(a,b) return a.pos < b.pos end)
  return t
end
function main()
  local lyrics = get_lyrics()
  if #lyrics==0 then reaper.ShowMessageBox("No markers found. Add markers with lyric lines.","Teleprompter",0) return end
  local hwnd = reaper.GetMainHwnd()
  -- Simple defer loop showing current marker near play cursor
  local function loop()
    local cur = reaper.GetPlayPosition()
    local current = "---"
    for i=1, #lyrics do
      if cur >= lyrics[i].pos then current = lyrics[i].name else break end
    end
    reaper.ClearConsole()
    reaper.ShowConsoleMsg(">> "..current.." <<\n\nNext:\n")
    for i=1, #lyrics do
      if lyrics[i].pos > cur then reaper.ShowConsoleMsg(lyrics[i].name.."\n") break end
    end
    reaper.defer(loop)
  end
  loop()
end
main()
