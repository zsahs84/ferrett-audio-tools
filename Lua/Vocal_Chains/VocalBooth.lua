--[[
  VocalBooth v1.0
  One-key vocal session setup for REAPER (built for UA Volt 176/Spark)

  What it does with ONE keypress:
  1. Creates "LEAD VOX" track: armed, record-ready, monitoring on
  2. Builds a full vocal chain: EQ -> Compressor -> DeEsser -> Saturation -> Delay/Verb sends
  3. Creates DOUBLE L + DOUBLE R tracks (pre-panned for stacking doubles)
  4. Creates an ADLIB track with throw-delay send
  5. Makes VERB + DELAY send buses (so your dry vocal stays punchy)
  6. Groups everything into a "VOCALS" folder

  Tip for Volt 176 users: run your 76 compressor on the way in (light, 2-4dB),
  and let the chain here do the fine shaping.

  Install: Actions > Show action list > New action > Load ReaScript
--]]

local r = reaper

local function addTrack(idx, name, color)
  r.InsertTrackAtIndex(idx, true)
  local tr = r.GetTrack(0, idx)
  r.GetSetMediaTrackInfo_String(tr, "P_NAME", name, true)
  if color then
    r.SetTrackColor(tr, r.ColorToNative(color[1], color[2], color[3]) | 0x1000000)
  end
  return tr
end

local function addFX(tr, fxname)
  return r.TrackFX_AddByName(tr, fxname, false, -1)
end

local function main()
  r.Undo_BeginBlock()
  r.PreventUIRefresh(1)

  local base = r.CountTracks(0)

  -- ===== FOLDER PARENT =====
  local folder = addTrack(base, "VOCALS", {255, 60, 60})
  r.SetMediaTrackInfo_Value(folder, "I_FOLDERDEPTH", 1)

  -- ===== LEAD VOX =====
  local lead = addTrack(base + 1, "LEAD VOX", {255, 120, 120})
  r.SetMediaTrackInfo_Value(lead, "I_RECARM", 1)          -- armed
  r.SetMediaTrackInfo_Value(lead, "I_RECMON", 1)          -- monitor on
  r.SetMediaTrackInfo_Value(lead, "I_RECINPUT", 0)        -- input 1 (Volt in 1)

  -- Chain: EQ -> Comp -> DeEss(ReaXcomp trick) -> Saturation
  local eq = addFX(lead, "ReaEQ")
  if eq >= 0 then
    r.TrackFX_SetParam(lead, eq, 0, 80 / 24000) -- HPF ~80Hz
  end
  addFX(lead, "ReaComp")     -- fine compression after your 76
  addFX(lead, "ReaXcomp")    -- use top band as de-esser (6-8kHz)
  addFX(lead, "JS: Saturation") -- gentle drive; swap for your fav plugin

  -- ===== DOUBLES =====
  local dl = addTrack(base + 2, "DOUBLE L", {255, 170, 100})
  r.SetMediaTrackInfo_Value(dl, "D_PAN", -0.45)
  addFX(dl, "ReaEQ")
  local dr = addTrack(base + 3, "DOUBLE R", {255, 170, 100})
  r.SetMediaTrackInfo_Value(dr, "D_PAN", 0.45)
  addFX(dr, "ReaEQ")

  -- ===== ADLIBS =====
  local ad = addTrack(base + 4, "ADLIBS", {255, 220, 100})
  addFX(ad, "ReaEQ")

  -- ===== SEND BUSES =====
  local verb = addTrack(base + 5, "VOX VERB", {120, 160, 255})
  addFX(verb, "ReaVerbate")
  r.SetMediaTrackInfo_Value(verb, "B_MAINSEND", 1)

  local dly = addTrack(base + 6, "VOX DELAY", {120, 220, 255})
  local d = addFX(dly, "ReaDelay")
  r.SetMediaTrackInfo_Value(dly, "I_FOLDERDEPTH", -1) -- close folder

  -- Sends: lead/adlibs -> verb + delay (post-fader)
  for _, src in ipairs({lead, dl, dr, ad}) do
    local s1 = r.CreateTrackSend(src, verb)
    r.SetTrackSendInfo_Value(src, 0, s1, "D_VOL", 0.15) -- subtle verb
    local s2 = r.CreateTrackSend(src, dly)
    r.SetTrackSendInfo_Value(src, 0, s2, "D_VOL", 0.10) -- subtle delay
  end

  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock("VocalBooth: build vocal session", -1)
  r.MB("Booth is built. LEAD VOX is armed on input 1.\nDoubles panned L/R, adlibs ready, verb + delay buses live.\n\nRun it back.", "VocalBooth", 0)
end

main()
