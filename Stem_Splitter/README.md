# Stem Splitter

A small native macOS app to replace the `auto_uvr.py` + `Split-Audio.lua` workflow.
Drop audio on the window (or the Dock icon), pick a method, and click **Split**.

- **13 built-in methods:** the original Full / Vocals / Instrumental pipelines, plus 2-, 4- and
  6-stem splits, lead vs backing vocals, Roformer de-reverb, denoise, drum-kit splits, and
  crowd removal.
- **Single Model…** runs any of the 160+ models in the audio-separator catalog.
- Queues several files (folders work too), shows per-step progress, and lets you preview a stem
  or drag it straight into REAPER.
- Output goes to `<song folder>/Stems/UVR/` with the same filenames as before, so
  `Autoproject_setup_master.lua` picks the stems up unchanged.

## Build

```bash
./build.sh            # -> build/Stem Splitter.app
./build.sh --install  # also copies it to ~/Applications
```

Needs Xcode or the Command Line Tools, plus a Python with `audio-separator` and `demucs`
(the build finds it; override with `STEM_PYTHON=/path/to/python ./build.sh`).

## How it fits together

| Piece | What it does |
|---|---|
| `app/*.swift` | SwiftUI front end: menu, queue, progress, results |
| `engine/stem_engine.py` | Runs a pipeline; prints `@@{json}` events on stdout and tqdm bars on stderr |
| `engine/pipelines.json` | The menu. Each step is "run model X on stem Y from an earlier step" |
| `Send_to_Stem_Splitter.lua` | REAPER action that opens the selected items in the app |

To add a method, use **File › Customize Pipelines…**. It copies `pipelines.json` to
`~/Library/Application Support/Stem Splitter/`, where you can edit it, then press **⌘R**. No
rebuild is needed. The `_help` block at the top of the file documents the step fields.

## Performance note

Roformer models need several GB of free RAM. If another large process (for example a local LLM
server) is holding memory, separation will page to disk and can be 50× slower.
