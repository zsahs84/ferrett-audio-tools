--[[
  DustMachine v1.0
  Instant lo-fi texture for REAPER — vinyl grit, tape wobble, and a
  "tape stop" item effect for transitions.

  TWO MODES (auto-detected):

  MODE A - Track mode (no item selected):
    Applies a dust chain to the SELECTED TRACK:
    - Subtle pitch wobble (wow/flutter feel via ReaPitch)
    - Bit/rate reduction (JS: Sonic-crusher style)
    - EQ rolloff (worn record curve)
    - Gentle saturation

  MODE B - Tape stop (item selected):
    Takes the selected item's LAST BEAT-ish chunk and writes a
    pitch-drop envelope (classic tape-stop transition into the next section).

  Install: Actions > Show action list > New action > Load ReaScript
--]]

local r = reaper

-- ============ USER SETTINGS ============
local STOP_LEN_SEC   = 0.8    -- length of the tape-stop at item end
local WOBBLE_CENTS   = 6      -- pitch wobble depth for track mode
-- =======================================

local function addFX(tr, fxname)
  return r.TrackFX_AddByName(tr, fxname, false, -1)
end

local function trackMode(tr)
  -- Dust chain
  local pitch = addFX(tr, "ReaPitch")
  if pitch >= 0 then
    -- tiny detune for tape drift character
    r.TrackFX_SetParam(tr, pitch, 3, 0.5 + (WOBBLE_CENTS / 100 / 2 / 12))
  end

  addFX(tr, "JS: Bitcrusher/Sample-rate reducer") -- if missing, harmless -1
  local eq = addFX(tr, "ReaEQ")
  if eq >= 0 then
    r.TrackFX_SetParam(tr, eq, 0, 55 / 24000)   -- HPF: vinyl can't do deep sub
  end
  addFX(tr, "JS: Saturation")

  local _, name = r.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  r.MB("Dust applied to: " .. (name ~= "" and name or "(unnamed track)") ..
       "\n\nOpen the FX chain to push the grit harder.\nTip: automate the EQ high cut for filter sweeps.", "DustMachine", 0)
end

local function tapeStopMode(item)
  local take = r.GetActiveTake(item)
  if not take then return end

  local pos = r.GetMediaItemInfo_Value(item, "D_POSITION")
  local len = r.GetMediaItemInfo_Value(item, "D_LENGTH")
  local stopStart = pos + len - STOP_LEN_SEC
  if stopStart <= pos then stopStart = pos + (len * 0.7) end

  -- Split so the stop is its own item (keeps the rest clean)
  local tail = r.SplitMediaItem(item, stopStart)
  if not tail then tail = item end
  local tailTake = r.GetActiveTake(tail)

  -- Enable pitch envelope via take pitch: simplest reliable trick =
  -- set playrate ramp using take "D_PLAYRATE" is static, so instead
  -- we use the take pitch envelope through chunk-free API:
  -- Use "Take: Toggle take pitch envelope" then write points.
  r.SetMediaItemSelected(tail, true)
  r.SetMediaItemSelected(item, false)
  r.Main_OnCommand(41612, 0) -- Take: Toggle take pitch envelope (show)

  local env = r.GetTakeEnvelopeByName(tailTake, "Pitch")
  if env then
    local tailLen = r.GetMediaItemInfo_Value(tail, "D_LENGTH")
    r.InsertEnvelopePoint(env, 0, 0, 5, 0.7, false, true)             -- start at pitch 0, bezier
    r.InsertEnvelopePoint(env, tailLen, -24, 5, 0.7, false, true)     -- drop 2 octaves
    r.Envelope_SortPoints(env)
  end

  -- fade out the tail so it dies like a real deck powering down
  r.SetMediaItemInfo_Value(tail, "D_FADEOUTLEN", STOP_LEN_SEC * 0.9)

  r.UpdateArrange()
  r.MB("Tape stop written on the last " .. STOP_LEN_SEC .. "s.\nDrag the envelope points to taste.", "DustMachine", 0)
end

local function main()
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)

  local item = r.GetSelectedMediaItem(0, 0)
  if item then
    tapeStopMode(item)
  else
    local tr = r.GetSelectedTrack(0, 0)
    if not tr then
      r.MB("Select a TRACK for the dust chain, or an ITEM for a tape stop.", "DustMachine", 0)
    else
      trackMode(tr)
    end
  end

  r.PreventUIRefresh(-1)
  r.Undo_EndBlock("DustMachine", -1)
end

main()
