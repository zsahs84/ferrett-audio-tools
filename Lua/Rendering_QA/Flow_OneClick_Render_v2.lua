-- Flow One-Click Render v2 - auto-names with song + date
local proj, projfn = reaper.EnumProjects(-1)
local _, song = reaper.GetProjectName(proj, "")
if song == "" then song = "FlowTrack" end
song = song:gsub("%.rpp$", "")
local date = os.date("%Y%m%d")

local path = reaper.GetProjectPath("").."/"
if path == "/" then path = reaper.GetExePath().."/" end

local skipped = {}

function render_bus(track_name, suffix)
  -- find track by name
  local track = nil
  for i=0,reaper.CountTracks(0)-1 do
    local tr = reaper.GetTrack(0,i)
    local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    if name == track_name then track = tr; break end
  end
  if not track then table.insert(skipped, track_name); return false end

  reaper.SetOnlyTrackSelected(track)
  reaper.Main_OnCommand(40728,0) -- solo
  local filename = path .. song .. "_" .. suffix .. "_" .. date
  reaper.GetSetProjectInfo_String(proj, "RENDER_FILE", filename, true)
  reaper.GetSetProjectInfo_String(proj, "RENDER_PATTERN", "", true)
  reaper.Main_OnCommand(42230,0) -- Render project using most recent settings
  reaper.Main_OnCommand(40728,0) -- unsolo
  return true
end

reaper.Undo_BeginBlock()
local rendered = {}
if render_bus("VOX BUS", "Vocals") then table.insert(rendered, song.."_Vocals_"..date) end
if render_bus("INST BUS", "Instrumental") then table.insert(rendered, song.."_Instrumental_"..date) end
if render_bus("MIX BUS", "Mix") then table.insert(rendered, song.."_Mix_"..date) end
reaper.Undo_EndBlock("Flow Render", -1)

local report = ""
if #rendered > 0 then report = report .. "Rendered:\n" .. table.concat(rendered, "\n") .. "\n" end
if #skipped > 0 then report = report .. "\nSkipped (track not found):\n" .. table.concat(skipped, "\n") end
if report == "" then report = "Nothing rendered - no matching bus tracks found." end
reaper.MB(report, "Flow Render", 0)
