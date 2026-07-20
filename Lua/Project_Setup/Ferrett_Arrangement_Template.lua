
-- Ferrett Arrangement Template - Underground Hip Hop
-- Creates markers and empty items for 16 bar verse / 8 bar chorus basement structure
function main()
  reaper.Undo_BeginBlock()
  local bpm = 86 -- basement sweet spot
  reaper.SetCurrentBPM(0, bpm, false)
  local sec_per_beat = 60 / bpm
  local bar = sec_per_beat * 4
  local markers = {
    {0, "Intro 4 bars - Drums only"},
    {bar*4, "Verse 1 16 bars - Bass + Drums minimal"},
    {bar*20, "Chorus 8 bars - Full Synth Wall"},
    {bar*28, "Verse 2 16 bars - Add ghost hats"},
    {bar*44, "Chorus 8 bars - Double Air layer"},
    {bar*52, "Bridge 4 bars - Bass + Vox only"},
    {bar*56, "Chorus Out 8 bars - All in, tape stop"},
  }
  for i, m in ipairs(markers) do
    reaper.AddProjectMarker2(0, false, m[1], 0, m[2], i, 0)
  end
  reaper.Undo_EndBlock("Ferrett: Arrangement Template 86 BPM", -1)
end
main()
