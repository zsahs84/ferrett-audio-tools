
-- Ferrett Stem Triage Tagger
-- Quick decision helper: tag each track as KEEP, RERECORD, MIDI, TRASH
function main()
  local track = reaper.GetSelectedTrack(0,0)
  if not track then return end
  local _, name = reaper.GetSetMediaTrackInfo_String(track, "P_NAME", "", false)
  local opts = "Keep Audio (groove good)|Rerecord 5-string (tone bad, notes good)|Convert to MIDI (notes messy)|Trash (AI junk)"
  gfx.init("Stem Triage", 0, 0, 0, 0, 0)
  gfx.x, gfx.y = gfx.mouse_x, gfx.mouse_y
  local ret = gfx.showmenu(opts)
  gfx.quit()
  local tags = {"[KEEP]","[RERECORD]","[MIDI]","[TRASH]"}
  if ret>0 and ret<=#tags then
    reaper.GetSetMediaTrackInfo_String(track, "P_NAME", tags[ret].." "..name, true)
    if ret==3 then
      reaper.SetMediaTrackInfo_Value(track, "B_MUTE", 1)
    end
  end
end
main()
