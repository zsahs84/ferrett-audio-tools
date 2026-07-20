-- Render_Amps_To_Audio.lua
-- F11: Render every "AMP - *" track to stem and disable live NAM

local function msg(s) reaper.ShowMessageBox(s, "Render Amps", 0) end

local amp_tracks = {}
for i=0, reaper.CountTracks(0)-1 do
  local tr = reaper.GetTrack(0,i)
  local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
  if name:match("^AMP %- ") then table.insert(amp_tracks, {tr=tr, name=name}) end
end

if #amp_tracks == 0 then msg("No tracks named 'AMP - *' found"); return end

reaper.Undo_BeginBlock()
reaper.PreventUIRefresh(1)

for _,item in ipairs(amp_tracks) do
  reaper.SetOnlyTrackSelected(item.tr)
  -- Action 41716: Track: Render tracks to stereo stem tracks (and mute originals)
  reaper.Main_OnCommand(41716, 0)
  -- New track is last selected
  local new_tr = reaper.GetSelectedTrack(0,0)
  if new_tr then
    local new_name = item.name:gsub("^AMP %- ", "AMP RENDER - ")
    reaper.GetSetMediaTrackInfo_String(new_tr, "P_NAME", new_name, true)
    reaper.SetTrackColor(new_tr, reaper.ColorToNative(90,200,90))
  end
  -- Disable FX on original
  local fx_count = reaper.TrackFX_GetCount(item.tr)
  for fx=0, fx_count-1 do reaper.TrackFX_SetEnabled(item.tr, fx, false) end
end

reaper.PreventUIRefresh(-1)
reaper.Undo_EndBlock("Render Amps to Audio", -1)
reaper.UpdateArrange()
msg("Rendered "..#amp_tracks.." amp tracks")
