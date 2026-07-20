--[[
  BeatBlocks v1.0
  Turn your 4/8-bar loop into a full track arrangement — instantly.

  What it does:
  1. Takes your TIME SELECTION (your main loop — select 4 or 8 bars)
  2. Duplicates everything inside it into a classic hip hop structure:

     INTRO(1x) -> VERSE(4x) -> HOOK(2x) -> VERSE(4x) -> HOOK(2x) -> OUTRO(1x)

  3. Drops color-coded region markers for each section
  4. Mutes the drums-ish tracks in the INTRO (any track named with
     "drum", "kick", "snare", "hat", "perc", "808") for a beat-drop moment

  Change the structure in the SONG table below.

  Install: Actions > Show action list > New action > Load ReaScript
--]]

local r = reaper

-- ============ USER SETTINGS ============
local SONG = {
  -- {name, repeats, muteDrums, color {r,g,b}}
  {"INTRO", 1, true,  {150, 150, 255}},
  {"VERSE 1", 4, false, {100, 220, 120}},
  {"HOOK",  2, false, {255, 120, 120}},
  {"VERSE 2", 4, false, {100, 220, 120}},
  {"HOOK",  2, false, {255, 120, 120}},
  {"OUTRO", 1, true,  {200, 160, 255}},
}
local DRUM_WORDS = {"drum", "kick", "snare", "hat", "perc", "808"}
-- =======================================

local function isDrumTrack(tr)
  local _, name = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  name = name:lower()
  for _, w in ipairs(DRUM_WORDS) do
    if name:find(w, 1, true) then return true end
  end
  return false
end

local function main()
  local tsStart, tsEnd = r.GetSet_LoopTimeRange(false, false, 0, 0, false)
  if tsEnd <= tsStart then
    r.MB("Make a TIME SELECTION over your loop first (drag in the ruler),\nthen run BeatBlocks.", "BeatBlocks", 0)
    return
  end
  local loopLen = tsEnd - tsStart

  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)

  -- Select all items within time selection
  r.Main_OnCommand(40289, 0) -- unselect all items
  r.Main_OnCommand(40717, 0) -- select all items in time selection

  local numSel = r.CountSelectedMediaItems(0)
  if numSel == 0 then
    r.MB("No items inside the time selection.", "BeatBlocks", 0)
    r.Undo_EndBlock("BeatBlocks (nothing)", -1)
    return
  end

  -- Copy source items info
  local srcItems = {}
  for i = 0, numSel - 1 do
    srcItems[#srcItems + 1] = r.GetSelectedMediaItem(0, i)
  end

  -- Build arrangement AFTER the loop (leave original untouched as your sketch)
  local cursor = tsEnd
  for _, section in ipairs(SONG) do
    local name, reps, muteDrums, col = section[1], section[2], section[3], section[4]
    local secStart = cursor

    for rep = 1, reps do
      local offset = cursor - tsStart
      for _, it in ipairs(srcItems) do
        local tr = r.GetMediaItem_Track(it)
        if not (muteDrums and isDrumTrack(tr)) then
          local newIt = r.AddMediaItemToTrack(tr)
          -- clone via chunk (carries take, fades, pitch, everything)
          local _, chunk = r.GetItemStateChunk(it, "", false)
          r.SetItemStateChunk(newIt, chunk, false)
          -- clear any pooled GUID collision by nudging position
          local origPos = r.GetMediaItemInfo_Value(it, "D_POSITION")
          r.SetMediaItemInfo_Value(newIt, "D_POSITION", origPos + offset)
        end
      end
      cursor = cursor + loopLen
    end

    -- Region marker for the section
    local color = r.ColorToNative(col[1], col[2], col[3]) | 0x1000000
    r.AddProjectMarker2(0, true, secStart, cursor, name, -1, color)
  end

  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock("BeatBlocks: build arrangement", -1)
  r.MB("Arrangement built after your loop:\nINTRO > VERSE > HOOK > VERSE > HOOK > OUTRO\n\nIntro/outro have drums muted for the drop.\nEdit the SONG table in the script to change structure.", "BeatBlocks", 0)
end

main()
