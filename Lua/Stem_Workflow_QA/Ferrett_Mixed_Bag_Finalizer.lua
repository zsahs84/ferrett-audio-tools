
-- Ferrett Mixed Bag Finalizer - QA check before mix
-- Scans project for common edge case failures
function main()
  local issues = {}
  for i=0, reaper.CountTracks(0)-1 do
    local tr = reaper.GetTrack(0,i)
    local _, name = reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", "", false)
    if name:find("%[TRASH%]") and reaper.GetMediaTrackInfo_Value(tr, "B_MUTE")==0 then
      table.insert(issues, name.." marked TRASH but not muted")
    end
    if name:find("BASS") and not name:find("5STR") then
      -- check for low notes handling
    end
  end
  -- check for Bluetooth warning
  local msg = "Final QA:\n"
  if #issues==0 then msg = msg.."No critical issues.\n" else for _,v in ipairs(issues) do msg=msg.."- "..v.."\n" end end
  msg = msg.."\nHeadphone check: Tracking=Xiberia Direct ON, Mix=Skullcandy AutoEQ, Vibe=Gamma+Sansui\nBan: JLab Go Air Pops OFF\nVolt knob = speakers only, headphone knob separate"
  reaper.ShowMessageBox(msg,"Ferrett Finalizer",0)
end
main()
