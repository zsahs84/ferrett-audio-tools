
-- Ferrett UVR5 Bridge v2
-- Automates calls to UVR5 CLI for basement workflow
-- Requires UVR5 installed and uvr5_cli in PATH
-- Models: MDX-Net Inst HQ3, Demucs v4 6 stems, VR DeEcho
function run_uvr(model, input_file, out_dir)
  local cmd = string.format('uvr5_cli --model "%s" -i "%s" -o "%s"', model, input_file, out_dir)
  reaper.ExecProcess(cmd, 0)
end
function main()
  local ret, wav = reaper.GetUserFileNameForRead("", "Select Flow mix to split", "")
  if not ret then return end
  local out = reaper.GetProjectPath("") .. "/UVR_Stems"
  reaper.RecursiveCreateDirectory(out, 0)
  -- Basement recommended chain
  run_uvr("MDX-Net Inst HQ 3", wav, out) -- main music vs vocal
  run_uvr("Demucs v4 6-stem", wav, out) -- drums bass other
  run_uvr("VR Architecture DeEcho Aggressive", wav, out) -- vocal cleanup
  reaper.ShowMessageBox("UVR5 done.\nCheck "..out.."\nFiles: drums.wav, bass.wav, other.wav, vocals_deecho.wav","UVR5 Bridge",0)
end
main()
