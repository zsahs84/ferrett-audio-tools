
-- Ferrett 5 Layer Synth Chorus Stack Builder
function main()
  reaper.Undo_BeginBlock()
  local folder = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.GetSetMediaTrackInfo_String(folder, "P_NAME", "SYNTH BUS - CHORUS", true)
  reaper.SetMediaTrackInfo_Value(folder, "I_FOLDERDEPTH", 1)
  local layers = {
    {"SUB - Sine Mono", "SINE Player"},
    {"BODY - Pad Wide", "VB-Dandy"},
    {"AIR - Octave High", "ReaEQ"},
    {"MOVEMENT - Trem Arp", "kHs Trance Gate"},
    {"GLUE - Sat", "Softube Saturation Knob"}
  }
  for i, info in ipairs(layers) do
    local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
    reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", info[1], true)
    reaper.TrackFX_AddByName(tr, info[2], false, 1)
    if i==3 then reaper.TrackFX_AddByName(tr, "ValhallaSupermassive", false, 1) end
    if i==4 then reaper.TrackFX_AddByName(tr, "kHs Dynamics", false, 1) end
  end
  local endcap = reaper.InsertTrackAtIndex(reaper.CountTracks(0), true)
  reaper.SetMediaTrackInfo_Value(endcap, "I_FOLDERDEPTH", -1)
  -- Bus glue
  reaper.TrackFX_AddByName(folder, "TDR Kotelnikov", false, 1)
  reaper.TrackFX_AddByName(folder, "Softube Saturation Knob", false, 1)
  reaper.Undo_EndBlock("Ferrett: Build 5 Layer Synth Stack", -1)
end
main()
