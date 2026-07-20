
-- Ferrett Cookbook Recipe Finder - Ingredient based
-- Asks what you have, suggests chains from your known arsenal
function main()
  local ingredients = "Bass, Guitar Clean, Guitar Distorted, Palm Mute, Rap Vox, Sung Vox, Blues Vox, Drums Acoustic, Drums Vinyl, Rhodes, Synth Pad, Sample Chop, 808 Sub"
  local ret, input = reaper.GetUserInputs("Ferrett Cookbook - What do you have?",1,"Ingredients (comma separated):",ingredients)
  if not ret then return end
  local has = {}
  for w in input:gmatch("[^,]+") do has[w:lower():gsub("%s+","")] = true end
  local recipes={}
  if has["bass"] and has["palmmute"] then table.insert(recipes,"LOCK STEP: Bass root 8ths + Guitar octave up palm mute -12dB, HPF 180Hz, push 5ms early") end
  if has["guitardistorted"] and has["synthpad"] then table.insert(recipes,"CHORUS WALL: Quad distorted L/R 100% + Synth Air octave high pass 2kHz, bus Kotelnikov 1.5dB") end
  if has["guitarclean"] and has["rapvox"] then table.insert(recipes,"BLUES HOOK: 4 bar IV-I slide guitar fill, rap stops, call response") end
  if has["rapvox"] and has["drumsvinyl"] then table.insert(recipes,"BASEMENT VERSE MINIMAL: Kick snare hats only, no verb, bass enters bar 5") end
  if has["bass"] and has["rhodes"] then table.insert(recipes,"SOUL POCKET: Rhodes 7th chords low voice, bass slides into root b3, leave space") end
  if has["sungvox"] and has["guitardistorted"] then table.insert(recipes,"ANTHEM CHORUS: Sung vox wide, distorted rhythm under synth pad, sidechain pad to kick") end
  if has["samplechop"] and has["drumsacoustic"] then table.insert(recipes,"CRATE GROOVE: Chop on C1-D#2, pitch -3 semitones, gate tight, layer acoustic kick") end
  if has["808sub"] and has["bass"] then table.insert(recipes,"SUB LAYER: Live bass HPF 60Hz, 808 plays root only mono, blend -6dB") end
  if #recipes==0 then table.insert(recipes,"Try: Bass + Drums + Rap Vox = classic boom bap. Add Palm Mute for lock.") end
  reaper.ShowMessageBox(table.concat(recipes,"\n\n"),"Ferrett Cookbook - "..#recipes.." recipes",0)
end
main()
