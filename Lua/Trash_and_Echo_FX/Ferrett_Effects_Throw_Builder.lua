
-- Ferrett Effects Throw Builder - Dub throws and tape stops
function main()
  reaper.Undo_BeginBlock()
  local tr = reaper.InsertTrackAtIndex(reaper.CountTracks(0),true)
  reaper.GetSetMediaTrackInfo_String(tr,"P_NAME","FX THROWS - DUB",true)
  reaper.TrackFX_AddByName(tr,"ValhallaSupermassive",false,1)
  reaper.TrackFX_AddByName(tr,"Galaxy Tape Echo",false,1)
  reaper.TrackFX_AddByName(tr,"ReaDelay",false,1)
  reaper.TrackFX_AddByName(tr,"ReaPitch",false,1) -- for tape stop automation
  reaper.ShowMessageBox("FX Throws:\nSupermassive Andromeda long, Galaxy 1/4 dotted 25% feedback, ReaDelay 350ms ping pong, ReaPitch automate -12 semitones over 1 bar for tape stop.\nSend vox and guitar slide tails here, automate send +6dB on last word of chorus","Ferrett",0)
  reaper.Undo_EndBlock("Ferrett: FX Throws",-1)
end
main()
