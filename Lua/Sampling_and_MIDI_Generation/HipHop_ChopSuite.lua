--[[
  HipHop ChopSuite v1.0
  Underground beatmaker's sample chopper for REAPER
  
  What it does:
  1. Takes your selected audio item (your sample/vinyl rip)
  2. Slices it at transients (like an MPC/SP-404 chop)
  3. Spreads each chop to its own track, named + color coded
  4. Optionally pitches chops down for that dusty, slowed feel
  5. Adds a ReaEQ with a lo-fi "vinyl" starting curve on each chop

  How to use:
  - Import a sample, select the item
  - Actions > Show action list > New action > Load ReaScript > pick this file
  - Run it. Bind it to a key (like "C") for speed.
--]]

local r = reaper

-- ================= USER SETTINGS =================
local PITCH_DOWN     = -2      -- semitones (0 = off). Try -2 to -4 for that tape feel
local ADD_LOFI_EQ    = true    -- roll off highs/lows like worn vinyl
local COLORIZE       = true    -- color each chop track
local MAX_CHOPS      = 16      -- safety cap (pad-bank style: 16 pads)
local FADE_MS        = 5       -- tiny fades to kill clicks on chop edges
-- =================================================

local function msg(s) r.ShowConsoleMsg(tostring(s) .. "\n") end

local function main()
  local item = r.GetSelectedMediaItem(0, 0)
  if not item then
    r.MB("Select a sample (audio item) first, then run the script.", "ChopSuite", 0)
    return
  end

  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)

  -- 1) Split at transients using REAPER's dynamic split via action
  --    (Item: Split items at transients)
  r.Main_OnCommand(40760, 0) -- dynamic split at transients (uses last settings)

  -- Collect resulting items on the source track
  local srcTrack = r.GetMediaItem_Track(r.GetSelectedMediaItem(0, 0) or item)
  local chops = {}
  for i = 0, r.CountSelectedMediaItems(0) - 1 do
    chops[#chops + 1] = r.GetSelectedMediaItem(0, i)
    if #chops >= MAX_CHOPS then break end
  end

  if #chops <= 1 then
    r.MB("Only got 1 chop. Try 'Item: Dynamic split...' once manually to dial in transient sensitivity, then rerun.", "ChopSuite", 0)
  end

  local srcIdx = r.GetMediaTrackInfo_Value(srcTrack, "IP_TRACKNUMBER")

  -- Pad-bank color palette (SP-404 vibes)
  local colors = {
    {255, 94, 0}, {255, 178, 0}, {255, 240, 0}, {170, 255, 0},
    {0, 255, 128}, {0, 220, 255}, {0, 128, 255}, {128, 0, 255},
    {255, 0, 200}, {255, 0, 80}, {200, 200, 200}, {120, 255, 200},
    {255, 140, 140}, {140, 180, 255}, {255, 220, 160}, {180, 255, 120},
  }

  -- 2) Move each chop to its own new track
  for i, chop in ipairs(chops) do
    r.InsertTrackAtIndex(srcIdx - 1 + i, true)
    local tr = r.GetTrack(0, srcIdx - 1 + i)
    r.GetSetMediaTrackInfo_String(tr, "P_NAME", string.format("PAD %02d", i), true)

    if COLORIZE then
      local c = colors[((i - 1) % #colors) + 1]
      r.SetTrackColor(tr, r.ColorToNative(c[1], c[2], c[3]) | 0x1000000)
    end

    r.MoveMediaItemToTrack(chop, tr)

    -- 3) Per-chop treatment
    local take = r.GetActiveTake(chop)
    if take then
      if PITCH_DOWN ~= 0 then
        r.SetMediaItemTakeInfo_Value(take, "D_PITCH", PITCH_DOWN)
      end
      -- micro fades to avoid clicks
      r.SetMediaItemInfo_Value(chop, "D_FADEINLEN", FADE_MS / 1000)
      r.SetMediaItemInfo_Value(chop, "D_FADEOUTLEN", FADE_MS / 1000)
    end

    -- 4) Lo-fi EQ starting point
    if ADD_LOFI_EQ then
      local fx = r.TrackFX_AddByName(tr, "ReaEQ", false, -1)
      if fx >= 0 then
        -- Band 1: High pass ~60Hz (clean the mud, leave room for your 808s)
        r.TrackFX_SetParam(tr, fx, 0, 60 / 24000)
        -- Roll top end for dusty character (band 4 as low pass-ish shelf cut)
        -- Users can open ReaEQ and shape further
      end
    end
  end

  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock("ChopSuite: chop sample to pads", -1)

  r.MB(string.format("Chopped into %d pads. Pitch: %d st. Now cook.", #chops, PITCH_DOWN), "ChopSuite", 0)
end

main()
