
-- Ferrett Gateway Distorted Rhythm Wall - Owned Only - Quad tracking ready
function main()
  reaper.Undo_BeginBlock()
  local folder = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(folder, "P_NAME", "GTR RHYTHM WALL GATEWAY", true)
  reaper.SetMediaTrackInfo_Value(folder, "I_FOLDERDEPTH", 1)
  for i=1,2 do
    local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
    local name = (i==1) and "GTR RHY L 100 GATEWAY" or "GTR RHY R 100 GATEWAY"
    reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", name, true)
    reaper.TrackFX_AddByName(tr, "uaudio_610_b", false, 1)
    reaper.TrackFX_AddByName(tr, "Gateway", false, 1) -- NAM+IR
    reaper.TrackFX_AddByName(tr, "kHs Gate", false, 1)
    reaper.TrackFX_AddByName(tr, "CHOWTapeModel", false, 1)
    reaper.TrackFX_AddByName(tr, "TDR Nova", false, 1)
    reaper.SetMediaTrackInfo_Value(tr, "D_PAN", (i==1) and -1 or 1)
  end
  local endcap = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.SetMediaTrackInfo_Value(endcap, "I_FOLDERDEPTH", -1)
  reaper.TrackFX_AddByName(folder, "TDR Kotelnikov", false, 1)
  reaper.TrackFX_AddByName(folder, "Drawmer S73", false, 1)
  reaper.ShowMessageBox(
    "DISTORTED RHYTHM WALL Gateway (Owned)\n\n"..
    "L/R Tracks:\n"..
    "1 610-B hot input +6dB\n"..
    "2 Gateway NAM+IR:\n"..
    "   NAM: Mesa JP2C Red-High or Dual Rect Red Channel or Peavey 6505 Red-High\n"..
    "   IR: Bogren Digital Heaviest Cab 4x12 SM57 Cap1in + C414 Cone1in + NT5 Room OR Gods Cab 1.4 4x12 SM57+MD421 blend\n"..
    "   Load both mic IRs in Gateway if it supports dual, otherwise load main SM57 in Gateway and blend second via internal mix\n"..
    "3 kHs Gate thresh -28dB for tight stops\n"..
    "4 CHOW 15ips for glue\n"..
    "5 Nova cut 350Hz -2dB for mix space\n\n"..
    "Bus: Kotelnikov 1.5dB glue ratio1.2 attack20 sidechain HPF120, S73 snap\n\n"..
    "Quad: duplicate L/R to L/R 80 with -6ms nudge for width, or keep double for clarity.\n"..
    "No separate ReaVerb needed - IR stays in Gateway.",
    "Ferrett Rhythm Wall",0)
  reaper.Undo_EndBlock("Ferrett: Gateway Rhythm Wall", -1)
end
main()
