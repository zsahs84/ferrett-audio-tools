MUSIC SCRIPTS AND TOOLS - FULL CATALOG & ORGANIZATION
Generated 2026-07-18. Covers everything in this folder after merging in the
"Ferrett_Master_Owned_Only" drop and four new top-level scripts
(BeatBlocks, DustMachine, HipHop_ChopSuite, VocalBooth).

======================================================================
WHERE SONGS LIVE: ~/Documents/Music Projects/
======================================================================
One folder per song lives at ~/Documents/Music Projects/<Song Name>/ - drop
the Flow master WAV in there, run the UVR pipeline on it (stems land in
Stems/UVR/ automatically), then run Autoproject_setup_master.lua in REAPER
and save the .rpp inside that same song folder. See the README.txt in that
folder for the full workflow. No script needed a hardcoded path added to
know about this - everything here works off whatever file/item is currently
selected. The one exception was run_uvr_pipeline.command's no-argument
fallback, which used to silently reprocess one specific old song; it now
opens a native file picker rooted at Music Projects/ instead. auto_uvr.py
got the same fallback for when it's launched without an argument at all.

======================================================================
FOLDER MAP
======================================================================
Music Scripts and Tools/
  auto_uvr.py                  <- UVR extraction GUI (Vocals/Inst/Full Pipeline)
  fadr_cloud.py                <- Fadr cloud MIDI-extraction backend (now the correct v1-API version)
  Split-Audio.lua              <- REAPER trigger for auto_uvr.py
  run_uvr_pipeline.command     <- double-clickable Terminal launcher for auto_uvr.py
  UVR_Models/                  <- persistent local model cache (BS-Roformer, MDX, DeEcho, etc.)
  Lua/                         <- all active ReaScripts, grouped by purpose (11 subfolders, see below)
  Shell_Scripts/                <- unpack.sh, unzip_nam_ir_library.zsh
  MIDI/Basement_Drum_Grooves_20/ <- 20 drum groove MIDI files + README
  Docs/
    Tone_Bibles_HTML/          <- 7 reference "bible" documents (Claude-artifact exports)
    Gear_Inventory/             <- OWNED_INVENTORY.txt
    Guides/                     <- Gateway_NAM_IR_Guide.txt, Bad_Room_Fix_Preset.txt
  Track_Templates/               <- .RTrackTemplate files
  Retired_Superseded/            <- 18 files kept for reference, not deleted (see section 5)
  .backup_20260718_092126/       <- pre-edit backups from this session

NOTE: auto_uvr.py, fadr_cloud.py, Split-Audio.lua, run_uvr_pipeline.command,
and UVR_Models/ were deliberately LEFT AT TOP LEVEL and not folded into Lua/
or Shell_Scripts/ - they resolve each other's paths (Split-Audio.lua finds
auto_uvr.py via its own script directory; auto_uvr.py finds UVR_Models the
same way; run_uvr_pipeline.command hardcodes the path to auto_uvr.py).
Moving any of them would require updating the others - not worth the risk
to a pipeline that's tested and working.

======================================================================
1. Lua/Pipeline_UVR_Fadr - stem separation & Fadr MIDI/chord import
======================================================================
Fadr_Chord_Mapper.lua
  Finds a Fadr chord-detection CSV near the selected audio item, parses ~25
  chord qualities (maj/min/dim/aug/sus/7ths/9-11-13/etc), and writes exact
  time-anchored MIDI chords + markers. THIS SESSION: now routes to a
  dedicated muted "Chords/Textures" track (auto-created if missing) instead
  of guessing a "synth bus" track.

Fadr_MIDI_Extract_v6_LastUsed.lua
  Glues the selected item, uploads it to Fadr's cloud API, polls for MIDI
  extraction, and loads the result into a VSTi picked from a custom GUI menu
  (SSD5, Sitala, Kontakt, Vital, Surge XT, NAM, etc). THIS SESSION: fixed a
  path bug - it was pointing at a stale/wrong fadr_cloud.py.
  RESOLVED (2026-08-15): the Fadr bearer JWT that used to sit in plaintext on
  line 2 has been moved out of the repo entirely. The script now reads it at
  runtime from ~/.fadr_api_key (chmod 600), so no key ships in the public repo.

Ferrett_FadrPlus_Organizer.lua
  Creates 5 empty tracks (fadr_drums/bass/keys/vocals/other) for manually
  dragging in a Fadr+ stem export. Simple placeholder-track generator.

Ferrett_GoogleFlow_Importer.lua
  Imports a Google Flow AI-generated song, creates a "FLOW ORIGINAL"
  reference track plus a 4-track triage folder (FLOW STEMS / RERECORD /
  MIDI REPLACE / KEEP AUDIO) to sort the AI output into.

======================================================================
2. Lua/Project_Setup - session & arrangement scaffolding
======================================================================
Autoproject_setup_master.lua
  The big one. Scans the audio item's folder tree for UVR/Fadr stems, builds
  a full REAPER routing session (vox/synth/bass/drum buses + sends + FX
  chains per stem), mutes the original master, archives unmatched Fadr
  stems. THIS SESSION: fixed a real gap - the deverb pass's output was never
  being picked up by the vocal-track matcher. Now correctly prioritizes the
  deverbed vocal file without accidentally grabbing a deverbed snare/other
  stem (added a find_in_all() helper requiring both tags in one filename).

BeatBlocks.lua  (new)
  Takes a time-selected 4/8-bar loop and duplicates it into a full arrangement
  (INTRO x1 -> VERSE x4 -> HOOK x2 -> VERSE x4 -> HOOK x2 -> OUTRO x1) with
  color-coded region markers, muting drum-named tracks in the intro/outro for
  a beat-drop effect. Structure is editable in the SONG table at the top.

Ferrett_Arrangement_Template.lua
  Sets project tempo to 86 BPM and drops markers for a fixed basement
  hip-hop structure (Intro/Verse/Chorus/Verse/Chorus/Bridge/Chorus Out).
  Markers only - no audio duplication (complements BeatBlocks, which
  duplicates real content; this just lays out an empty map to track against).

======================================================================
3. Lua/Bus_Builders
======================================================================
Ferrett_Bass_Bus_Builder.lua   - 5-string bass bus: tuner > SVT-VR > Nova > 1176 > IVGI2 > HPF28
Ferrett_Drum_Bus_Builder.lua   - Drum bus: Transient Shaper > CHOW > Kotelnikov > S73
Ferrett_Synth_Stack_Builder.lua - 5-layer synth chorus stack (Sub/Body/Air/Movement/Glue) in a folder

======================================================================
4. Lua/Vocal_Chains
======================================================================
VocalBooth.lua  (new)
  One-key full vocal SESSION builder (not just a tone chain): creates a
  "VOCALS" folder containing an armed/monitoring Lead Vox with EQ->Comp->
  DeEsser->Saturation, panned Double L/R tracks, an Adlib track, and
  Verb/Delay send buses. Tailored to a UA Volt 176 input chain. Run this
  FIRST to build the session, then apply one of the tone-chain scripts below
  onto the LEAD VOX track it creates.

Flow_Vocal_Pro_v2.lua
  Cheap-mic/bad-room fix chain: ReaEQ (bad room preset) > TDR Nova > ReaComp
  > ReaXcomp de-ess > Saturation Knob > Graillon 2 > OTT.

Ferrett_Vocal_Chain_Chorus.lua / _Rap.lua
  Two produced-room chains (good mic assumed): melodic-chorus-wide vs.
  percussive-rap-tight, both using owned UAD/kHs gear.

Ferrett_Vocal_Blues_Grit.lua
  Sung blues-chorus chain: 610-A drive, 1176, Sat Knob, Sound City room,
  Supermassive hall, Nova de-ess.

Ferrett_Owned_Comp_Rap.lua / Ferrett_Owned_EQ_RapVox.lua
  Split-module versions (comp-only / EQ-only) of a rap vocal chain, built
  strictly from owned gear (1176, kHs Dynamics, Kotelnikov / TDR Nova, kHs
  3-Band, 610-B).

======================================================================
5. Lua/Guitar_Bass_Tone
======================================================================
Load_Mega_Tone_Menu.lua
  The most mature tone loader: reads a real preset database
  (~/Music/NAM_Rig/presets.txt), builds a nested right-click menu, loads
  Gateway + a standard mix chain + the preset's specific FX. THIS SESSION:
  added row validation (malformed/duplicate preset lines now get flagged in
  a single warning popup instead of silently vanishing) and a missing-file
  check before the Finder-reveal step.

Ferrett_Gateway_Bass_5String_Pocket.lua / Ferrett_Owned_Bass_5String_Pocket.lua
  Same concept (5-string bass tone), two plugin paths: Gateway (loads your
  NAM captures + IRs in one plugin) vs Owned (Ampeg SVTVR Classic plugin
  directly + ReaVerb for IR) - a deliberate pair, not a duplicate. Pick
  Gateway for the real captured amp tone, Owned for zero-latency tracking.

Ferrett_Gateway_Guitar_Blues_Edge.lua / Ferrett_Owned_Guitar_Blues_Edge.lua
Ferrett_Gateway_Guitar_Distorted_Rhythm_Wall.lua / Ferrett_Owned_Guitar_Distorted_Wall.lua
Ferrett_Gateway_Guitar_PalmMute_Harmony.lua
  Same Gateway-vs-Owned pairing pattern for guitar tones (blues edge,
  distorted rhythm wall w/ quad tracking, palm-mute harmony under bass).

Ferrett_Bass_Blues_Slide.lua   - B15N + IVGI2 + LA-2A + Supermassive, for slide/ghost-pop bass technique
Ferrett_Keys_Rhodes_Basement.lua - VB-Dandy + Pure Plate + Kotelnikov + CHOW, warbly basement Rhodes
Ferrett_Drum_Vinyl_Crunch.lua  - ReaSamplOmatic5000 kit + Cassette + IVGI2 + Transient Shaper + Supermassive

Ferrett_ToneMatrix_Expanded_150.lua
  150 procedurally-generated amp/cab/mic pairings (bass+guitar), loaded via
  plugin + manual ReaVerb IR. THIS SESSION: fixed a real crash bug - it
  called reaper.ShowPopupMenu(menu) with one argument, but REAPER's actual
  API signature requires (name, x, y, ...); that call would have errored
  every time the menu was opened. Replaced with the correct gfx.showmenu()
  pattern (same fix applied to 5 other scripts - see section 6).

Ferrett_Gateway_ToneMatrix_150_Owned.lua
  Same concept as above but with REAL owned NAM captures and IR names
  (pulled from your actual gear inventory) instead of generic placeholders,
  loaded via Gateway. Same popup-menu bug, same fix applied.

======================================================================
6. Lua/Trash_and_Echo_FX
======================================================================
DustMachine.lua  (new)
  Two auto-detected modes: (A) track mode - applies a lo-fi dust chain
  (pitch wobble, bitcrush, EQ rolloff, saturation) to the selected track;
  (B) item mode - writes an ACTUAL pitch-drop envelope for a tape-stop
  transition on the selected item's last ~0.8s. This is a genuine automation
  upgrade over Ferrett_Effects_Throw_Builder's approach below (which only
  adds the plugin and tells you to automate it by hand).

Ferrett_Effects_Throw_Builder.lua
  Builds a dub/tape-stop FX-throw bus (Supermassive, Galaxy Tape Echo,
  ReaDelay, ReaPitch) with manual automation instructions.

Ferrett_Owned_TapeEcho_8Presets.lua
  8-preset echo menu (Slap 110/Dub Throw 350/Old School Plate/LoFi Warble/
  Stereo Ping Pong/Megaphone Slap/Blues Call/Basement Chamber), owned gear
  only. Had the same ShowPopupMenu bug - fixed this session.

Ferrett_Owned_Trash_Morph_Container.lua
  One-knob "mild to megaphone" morph using an FX Container with owned
  plugins, with a graceful fallback to a flat chain if containers aren't
  supported. THIS SESSION: this folder had TWO files with the identical
  name in different source folders (03_Owned_Only_Actual vs
  04_Gateway_NAM_IR) - kept the newer/better one (has the fallback check),
  archived the older draft to Retired_Superseded/.

Ferrett_Owned_TrashVocal_6Stages_Gateway.lua
  One popup menu covering all 6 trash-vocal stages (Mild Tape -> Warm
  Cassette -> Crunch -> LoFi Radio -> Telephone AM -> Beastie Megaphone).
  THIS SESSION: (1) fixed the ShowPopupMenu crash bug, (2) restored 4 FX
  steps that were missing compared to the original per-stage scripts it was
  meant to replace (kHs Stereo in stage 1, kHs Bitcrush in stage 4, IVGI2 +
  kHs Compressor in stage 6) - the combined version had silently dropped
  them. The six individual Ferrett_Owned_Trash_StageN_*.lua scripts it
  duplicates were archived to Retired_Superseded/ now that this one is
  actually correct and complete.

======================================================================
7. Lua/MIDI_Cleanup
======================================================================
Ferrett_GhostNote_Purge.lua    - deletes AI-hallucinated notes shorter than 1/32nd
Ferrett_Legato_Fix.lua         - forces a small gap between overlapping notes so mono synths retrigger
Ferrett_CC_Cleanup.lua         - deletes hallucinated pitch-bend and mod-wheel CC1 data
Ferrett_Bass_Range_Fix.lua     - moves notes below E1 up an octave, protects keyswitch zone
Ferrett_Velocity_Stalk_Fix.lua - detects flat AI velocity (>80% identical) and rebuilds musical dynamics
Ferrett_Drum_Humanize_Pocket.lua - humanizes timing/velocity, keeps kick/snare tight, ghosts loose, drums pushed 4 ticks late for pocket

Ferrett_Basement_Clean_Macro.lua
  One-click chain of the 5 scripts above. THIS SESSION: this was actually
  duplicating their logic inline (copy-pasted, not calling the real scripts)
  AND claimed to run Velocity Stalk Fix in its own description while never
  actually doing so - a real correctness bug. Fixed: added the missing
  velocity-stalk step for real, removed a dead unused helper function
  (run_action, never called), added the random seed the new step needs.

======================================================================
8. Lua/Sampling_and_MIDI_Generation
======================================================================
HipHop_ChopSuite.lua  (new)
  Fully automated sample chopper: splits the selected item at transients,
  moves each chop to its own new colored/named track (PAD 01, PAD 02...),
  applies pitch-down + a starting lo-fi EQ per chop. This actually finishes
  the job - see note on Ferrett_Transient_To_MIDI.lua below.

Ferrett_Sample_Chop_Template.lua
  Different purpose from ChopSuite: builds 16 EMPTY MIDI trigger pads
  (C1-D#2) for a ReaSamplOmatic5000-based "play live" chop kit, rather than
  auto-slicing one existing recording. Kept as a separate, genuinely
  different workflow.

Ferrett_MIDI_From_Audio_Melody.lua
  Adds ReaTune to a take for humming/synth-line-to-MIDI conversion, with
  instructions to enable pitch-to-MIDI and re-record.

(Ferrett_Transient_To_MIDI.lua was RETIRED - see section 9. HipHop_ChopSuite
does everything it attempted, but actually finishes automatically instead of
stopping halfway with manual instructions.)

======================================================================
9. Lua/Stem_Workflow_QA
======================================================================
Ferrett_Stem_Triage_Tagger.lua  - quick popup to tag a track KEEP/RERECORD/MIDI/TRASH (auto-mutes TRASH). ShowPopupMenu bug fixed.
Ferrett_Synth_Keep_vs_Replace.lua - popup for 3 synth-fix scenarios (mono pad/out-of-key lead/thin chorus). ShowPopupMenu bug fixed. NOTE: one menu branch calls a hardcoded action-list ID ("_RS Ferrett_Synth_Stack_Builder") that almost certainly won't resolve - REAPER generates its own IDs per-machine when a script is imported, so this string is very unlikely to match. Left as-is since I can't predict your real action ID from here; if that branch silently does nothing, that's why.
Ferrett_Mixed_Bag_Finalizer.lua - pre-mix QA scan: flags [TRASH]-tagged tracks that aren't muted, shows a headphone-check reminder
Ferrett_Drum_Keep_Augment.lua  - adds a parallel crush send (1176 + Decapitator) without replacing the original drums
Ferrett_Drum_Full_MIDI_Replace.lua - instructions/track setup for fully replacing messy AI drums with SSD5 MIDI
Ferrett_Bass_Rerecord_Helper.lua - creates a DI guide track w/ tuner for re-recording AI bass with a real 5-string

======================================================================
10. Lua/Rendering_QA
======================================================================
Flow_OneClick_Render_v2.lua
  Solos + renders VOX/INST/MIX buses to dated filenames. THIS SESSION:
  previously failed silently if a bus track was missing/misnamed - now
  reports exactly which buses rendered and which were skipped.

Render_Amps_To_Audio.lua
  Renders every "AMP - *" track to a stem, disables live amp-sim FX on the
  original (freeze workflow for CPU relief / re-amp safety).

======================================================================
11. Lua/Reference_Tools
======================================================================
lyrics.lua
  Floating lyrics-prompter window driven by project markers. THIS SESSION:
  added a dimmed "next line" preview, and fixed a real bug where the display
  never cleared its background between frames (text could visually smear).
  This is the canonical prompter - Ferrett_Teleprompter.lua duplicated this
  with an inferior console-only implementation and was retired.

Ferrett_Cookbook_Recipe_Finder.lua
  Asks what elements you have (bass, guitar, vox type, drums, etc.) and
  suggests genre-appropriate arrangement combos from a small rule table.

======================================================================
12. Shell_Scripts/
======================================================================
unpack.sh                    - batch-unzips NAM amp packs into ~/Music/NAM_Rig/Amps/<name>/
unzip_nam_ir_library.zsh     - watches ~/Downloads for zips, auto-sorts into NAM_Rig/Amps vs /IRs by filename, strips __MACOSX junk

======================================================================
13. MIDI/Basement_Drum_Grooves_20/
======================================================================
20 individual 4-bar drum groove MIDI files, 76-94 BPM, 52-64% swing, pocket
nudges baked in. Mapped for SSD5 (kick 36, snare 38, ghost notes 12-28 vel,
hats 42/46). See README.txt in that folder for the full mapping/workflow
notes (drag from REAPER Media Explorer, tempo match ON).

======================================================================
14. Docs/
======================================================================
Tone_Bibles_HTML/ - 7 self-contained reference documents (React-artifact
  exports, ~200KB each): basement production bible, Cubase3-to-REAPER
  migration guide, mixed-bag workflow, owned-gear inventory bible, tone
  cookbook, trash-vocal/tape-echo lab, and the EQ/comp/signal-chain bible.
Gear_Inventory/OWNED_INVENTORY.txt - plaintext scan of owned amps/EQ/dyn/FX/instruments/NAM captures/IRs
Guides/Gateway_NAM_IR_Guide.txt - workflow notes on keeping IRs loaded inside Gateway vs separate ReaVerb, plus recommended NAM+IR pairings per tone
Guides/Bad_Room_Fix_Preset.txt - exact ReaEQ/Nova/Saturation/Graillon/OTT settings for cheap-mic/untreated-room vocals (matches Flow_Vocal_Pro_v2.lua)

======================================================================
15. Track_Templates/
======================================================================
NAM_Re-Amp.RTrackTemplate       - re-amping track template
BASS_5STR_Basement.RTrackTemplate - 5-string bass basement track template

======================================================================
16. RETIRED / SUPERSEDED (kept in Retired_Superseded/, not deleted)
======================================================================
No git in this folder, so nothing was permanently deleted - if any of these
judgment calls are wrong, the files are all still here to restore.

Ferrett_Teleprompter.lua
  -> Duplicate of lyrics.lua. Console-text-only, no next-line preview, no
     floating window. lyrics.lua is strictly better and now has feature parity+.

Ferrett_Fadr_CSV_To_Markers.lua
  -> Duplicate of Lua/Pipeline_UVR_Fadr/Fadr_Chord_Mapper.lua. Only handles
     maj/min/7 (vs. Fadr_Chord_Mapper's ~25 chord qualities), no PPQ-exact
     time anchoring, less robust CSV discovery.

Ferrett_UVR5_Bridge.lua
  -> BROKEN: calls a `uvr5_cli` binary that doesn't exist on this machine
     (we use the audio-separator Python package). Also duplicates the
     purpose of Split-Audio.lua + auto_uvr.py, which are tested and working.

Ferrett_Owned_Trash_Morph_Container_v1_draft.lua
  -> Older draft of the file kept active in Lua/Trash_and_Echo_FX/. Two
     files shared the exact same name in different source folders; the
     newer one (with graceful container-unsupported fallback) was kept.

Ferrett_Owned_TapeEcho_Slap110.lua, Ferrett_Owned_TapeEcho_DubThrow350.lua
  -> Both fully subsumed as presets #1 and #2 of
     Ferrett_Owned_TapeEcho_8Presets.lua.

Ferrett_Owned_Trash_Stage1_Mild.lua through Stage6_Megaphone.lua (6 files)
  -> Subsumed by Ferrett_Owned_TrashVocal_6Stages_Gateway.lua, which was
     fixed this session to restore the FX steps it had been missing
     relative to these originals (see section 6). Once verified complete,
     one menu-driven file is easier to maintain than six.

Ferrett_ToneMatrix_Basement.lua
  -> Only 5 of 50 presets were actually authored; the remaining 45 were
     unauthored placeholders ("Basement Preset 6" / IR_6, etc). Superseded
     by Ferrett_ToneMatrix_Expanded_150.lua (150 real procedural presets,
     bass+guitar) and Ferrett_Gateway_ToneMatrix_150_Owned.lua (real owned
     gear names). Expanding the placeholders further would have just
     duplicated what those two already cover.

Ferrett_Guitar_Blues_Chain.lua, Ferrett_Guitar_Distorted_Rhythm.lua,
Ferrett_Guitar_PalmMute_Harmony.lua
  -> Generic drafts using a bare "NAM" plugin placeholder with no specific
     capture named. Superseded by the Owned/Gateway variants in
     Lua/Guitar_Bass_Tone/, which specify exact NAM captures and IRs from
     your real gear inventory.

Ferrett_Transient_To_MIDI.lua
  -> Mostly just opens REAPER's Dynamic Split dialog and tells you to
     finish the job by hand (drag to ReaSamplOmatic, remap notes, etc).
     HipHop_ChopSuite.lua actually automates the full job end to end.

fadr_cloud_loose_copy_from_Documents_root.py
  -> See section 17. This was the file Fadr_MIDI_Extract_v6_LastUsed.lua
     was actually calling from ~/Documents/ root (not this folder). It's
     now been promoted to be the canonical fadr_cloud.py in this folder,
     and the Lua script's path was corrected to point here instead.

======================================================================
17. OTHER FIXES MADE THIS SESSION (not folder/dedup related)
======================================================================
- fadr_cloud.py cross-folder duplicate: there were TWO different versions -
  one sitting in this folder (85 lines, called fictional /v2/ Fadr API
  endpoints that likely never worked) and a different, more advanced one at
  ~/Documents/fadr_cloud.py (158 lines, real v1 API endpoints, proper bass-
  MIDI selection logic, real HTTP error handling) which is the one the Lua
  script actually invoked. Consolidated: the working version is now the only
  copy, living in this folder; Fadr_MIDI_Extract_v6_LastUsed.lua's path was
  corrected to match. The stale version is backed up in .backup_20260718_092126/.

- reaper.ShowPopupMenu(menu) bug: REAPER's actual API signature is
  ShowPopupMenu(name, x, y, hwndParentOptional, ...) - not a simple
  "pass a string, get an index back" call. Six scripts assumed the latter
  and would have errored the moment their menu was opened:
    Ferrett_Gateway_ToneMatrix_150_Owned.lua
    Ferrett_ToneMatrix_Expanded_150.lua
    Ferrett_Owned_TapeEcho_8Presets.lua
    Ferrett_Owned_TrashVocal_6Stages_Gateway.lua
    Ferrett_Synth_Keep_vs_Replace.lua
    Ferrett_Stem_Triage_Tagger.lua
  All six fixed to use the gfx.init()/gfx.showmenu()/gfx.quit() pattern that
  Load_Mega_Tone_Menu.lua already used correctly and provably works.

======================================================================
18. STILL FLAGGED, NOT CHANGED (needs your call)
======================================================================
- RESOLVED (2026-08-15): Fadr_MIDI_Extract_v6_LastUsed.lua no longer contains
  a hardcoded Fadr bearer JWT. The key was moved to ~/.fadr_api_key (chmod 600)
  and is read at runtime, so nothing sensitive is in the public repo. Verified
  against the published raw file, not just the local copy.
- auto_uvr.py disables SSL certificate verification globally for its
  Python process. Left as-is in case it's working around a real local
  cert issue, but it does mean a network MITM could swap in a bad model
  file undetected.
- Ferrett_Synth_Keep_vs_Replace.lua's third menu option references a
  REAPER action-list ID that's very unlikely to resolve on your machine
  (see section 9) - low severity (silently does nothing rather than erroring)
  but worth knowing about if that button seems to do nothing.
