--[[
  Glitch Stutter Slicer - GUI + Audition (REAPER + ReaImGui)
  ---------------------------------------------------------
  Interactive glitch/IDM edit machine. Dial slices + chaos, toggle which
  tricks are allowed, GLITCH, then AUDITION the result.

  Because this edits AUDIO (not MIDI), audition plays the actual item via
  the transport: it drops the edit cursor at the item start and starts
  playback, looping over the item's time selection. STOP halts transport.

  Requires: ReaImGui (via ReaPack).
]]

local ctx = reaper.ImGui_CreateContext('Glitch Slicer')
local FONT = reaper.ImGui_CreateFont('sans-serif', 14)
reaper.ImGui_Attach(ctx, FONT)

-- State
local slices, chaos = 16, 60
local en_repeat, en_reverse, en_pitch, en_half = true, true, true, true
local max_pitch = 7
local status = "Select an audio item and press GLITCH."
local audition_item = nil  -- item to loop for audition

local function glitch_slice(item, tricks)
  math.randomseed(reaper.time_precise()*1e6 + math.random(1000))
  if math.random(100) > chaos then return end
  if #tricks == 0 then return end
  local take = reaper.GetActiveTake(item)
  if not take then return end
  local trick = tricks[math.random(#tricks)]

  if trick == "repeat" then
    local reps = 2 ^ math.random(1,3)
    local pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
    local len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
    local sub = len / reps
    reaper.SetMediaItemInfo_Value(item, "D_LENGTH", sub)
    local track = reaper.GetMediaItem_Track(item)
    for r = 1, reps-1 do
      local ni = reaper.AddMediaItemToTrack(track)
      local okc, chunk = reaper.GetItemStateChunk(item, "", false)
      if okc then reaper.SetItemStateChunk(ni, chunk, false) end
      reaper.SetMediaItemInfo_Value(ni, "D_POSITION", pos + r*sub)
      reaper.SetMediaItemInfo_Value(ni, "D_LENGTH", sub)
    end
  elseif trick == "reverse" then
    reaper.SelectAllMediaItems(0, false)
    reaper.SetMediaItemSelected(item, true)
    reaper.Main_OnCommand(41051, 0)
  elseif trick == "pitch" then
    local shift = math.random(-max_pitch, max_pitch)
    if shift == 0 then shift = 12 end
    reaper.SetMediaItemTakeInfo_Value(take, "D_PITCH", shift)
  elseif trick == "half" then
    reaper.SetMediaItemTakeInfo_Value(take, "D_PLAYRATE", 0.5)
    reaper.SetMediaItemTakeInfo_Value(take, "B_PPITCH", 0)
  end
end

local function do_glitch()
  local item = reaper.GetSelectedMediaItem(0, 0)
  if not item then status = "No audio item selected!"; return end

  local tricks = {}
  if en_repeat  then tricks[#tricks+1] = "repeat" end
  if en_reverse then tricks[#tricks+1] = "reverse" end
  if en_pitch   then tricks[#tricks+1] = "pitch" end
  if en_half    then tricks[#tricks+1] = "half" end
  if #tricks == 0 then status = "Enable at least one trick!"; return end

  reaper.Undo_BeginBlock()
  reaper.PreventUIRefresh(1)

  local pos = reaper.GetMediaItemInfo_Value(item, "D_POSITION")
  local len = reaper.GetMediaItemInfo_Value(item, "D_LENGTH")
  local slen = len / slices

  local list = { item }
  local cur = item
  for i = 1, slices-1 do
    local right = reaper.SplitMediaItem(cur, pos + i*slen)
    if right then list[#list+1] = right; cur = right end
  end
  for _, s in ipairs(list) do glitch_slice(s, tricks) end

  reaper.PreventUIRefresh(-1)
  reaper.Undo_EndBlock("Glitch stutter slice", -1)
  reaper.UpdateArrange()

  -- Remember region [pos, pos+len] for audition
  audition_item = { pos = pos, len = len }
  status = ("Glitched %d slices. Press AUDITION to loop it."):format(#list)
end

local function is_playing()
  return (reaper.GetPlayState() & 1) == 1
end

local function audition()
  if not audition_item then status = "Glitch something first."; return end
  -- Set a loop time selection over the glitched region and play looped
  reaper.GetSet_LoopTimeRange(true, true, audition_item.pos,
    audition_item.pos + audition_item.len, false)
  reaper.SetEditCurpos(audition_item.pos, false, true)
  reaper.GetSetRepeat(1)                 -- enable repeat/loop
  reaper.Main_OnCommand(1007, 0)         -- Transport: Play
end

local function stop_audition()
  reaper.Main_OnCommand(1016, 0)         -- Transport: Stop
end

local function loop()
  reaper.ImGui_PushFont(ctx, FONT)
  reaper.ImGui_SetNextWindowSize(ctx, 400, 350, reaper.ImGui_Cond_FirstUseEver())
  local visible, open = reaper.ImGui_Begin(ctx, 'Glitch Stutter Slicer', true)
  if visible then
    local ch
    ch, slices = reaper.ImGui_SliderInt(ctx, 'Slices', slices, 2, 64)
    ch, chaos  = reaper.ImGui_SliderInt(ctx, 'Chaos %', chaos, 0, 100)

    reaper.ImGui_Separator(ctx)
    reaper.ImGui_Text(ctx, 'Allowed tricks:')
    ch, en_repeat  = reaper.ImGui_Checkbox(ctx, 'Repeat / stutter', en_repeat)
    ch, en_reverse = reaper.ImGui_Checkbox(ctx, 'Reverse', en_reverse)
    ch, en_pitch   = reaper.ImGui_Checkbox(ctx, 'Pitch shift', en_pitch)
    reaper.ImGui_SameLine(ctx)
    reaper.ImGui_SetNextItemWidth(ctx, 110)
    ch, max_pitch  = reaper.ImGui_SliderInt(ctx, '+/- semis', max_pitch, 1, 24)
    ch, en_half    = reaper.ImGui_Checkbox(ctx, 'Half-speed', en_half)

    reaper.ImGui_Separator(ctx)
    if reaper.ImGui_Button(ctx, 'GLITCH', 130, 34) then do_glitch() end
    reaper.ImGui_SameLine(ctx)

    local playing = is_playing()
    if reaper.ImGui_Button(ctx, playing and 'STOP' or 'AUDITION', 130, 34) then
      if playing then stop_audition() else audition() end
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'Undo', 70, 34) then
      reaper.Main_OnCommand(40029, 0); status = "Undone."
    end

    reaper.ImGui_Separator(ctx)
    reaper.ImGui_TextColored(ctx, 0xFF88AAFF, status)
    reaper.ImGui_End(ctx)
  end
  reaper.ImGui_PopFont(ctx)
  if open then reaper.defer(loop) end
end

reaper.defer(loop)
