#!/usr/bin/env python3
# ---------------------------------------------------------------------------
# REQUIRES UVR5 separation models via the `audio-separator` package. Run this
# with the python from the virtualenv you installed it into — either invoke it
# as  /path/to/venv/bin/python auto_uvr.py,  or use run_uvr_pipeline.command,
# which does that for you. Edit PROJECTS_DIR below if your layout differs.
# ---------------------------------------------------------------------------
import os, sys, glob, subprocess, tkinter as tk, ssl
from tkinter import filedialog
os.environ["PATH"] += os.pathsep + "/opt/homebrew/bin" + os.pathsep + "/usr/local/bin"
os.environ["PYTORCH_MPS_HIGH_WATERMARK_RATIO"] = "0.0"
try:
    import certifi
    ssl._create_default_https_context = lambda: ssl.create_default_context(cafile=certifi.where())
except ImportError:
    pass

PROJECTS_DIR = os.path.expanduser("~/Documents/Music Projects")

if len(sys.argv) < 2:
    os.makedirs(PROJECTS_DIR, exist_ok=True)
    picker = tk.Tk(); picker.withdraw()
    src = filedialog.askopenfilename(
        title="Select master WAV",
        initialdir=PROJECTS_DIR,
        filetypes=[("Audio", "*.wav *.mp3 *.flac"), ("All files", "*.*")],
    )
    picker.destroy()
    if not src:
        print("Error: No input file selected"); sys.exit(1)
else:
    src = sys.argv[1]
out_dir = os.path.join(os.path.dirname(src), "Stems", "UVR")
os.makedirs(out_dir, exist_ok=True)

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_DIR = os.path.join(SCRIPT_DIR, "UVR_Models") # persistent - /tmp gets swept by macOS
# BS-Roformer-Viperx-1297: vocals SDR 11.77 / inst SDR 16.45 vs Kim_Vocal_2's 10.18 / 15.36.
# Filename must stay "(Vocals)_model_bs_roformer..." - Autoproject_setup_master.lua's
# find_in() priority list matches on that exact pattern.
M_VOCALS = "model_bs_roformer_ep_317_sdr_12.9755.ckpt"
M_INST = "UVR-MDX-NET-Inst_HQ_3.onnx"
M_DEVERB = "UVR-DeEcho-DeReverb.pth"
M_DEMUCS = "htdemucs_6s"
M_DRUMS = "MDX23C-DrumSep-aufr33-jarredou.ckpt" # <-- correct name for 0.44.3

from audio_separator.separator import Separator

def sep_for():
    return Separator(
        model_file_dir=MODEL_DIR,
        output_dir=out_dir,
        output_format="WAV",
        normalization_threshold=0.9,
    )

def run_model(model, inp):
    print(f"\n⚡ {model} -> {os.path.basename(inp)}")
    if "htdemucs" in model.lower():
        wrap = (
            "import ssl, runpy\n"
            "try:\n"
            "    import certifi\n"
            "    ssl._create_default_https_context = lambda: ssl.create_default_context(cafile=certifi.where())\n"
            "except ImportError:\n"
            "    pass\n"
            "runpy.run_module('demucs', run_name='__main__')"
        )
        cmd = [sys.executable, "-O", "-c", wrap, "-n", model, "-d", "mps", "-o", out_dir, inp]
        result = subprocess.run(cmd, check=False)
        if result.returncode != 0:
            print(f"⚠️  Demucs ({model}) exited with code {result.returncode} - downstream steps for this stem will be skipped")
        return
    s = sep_for()
    s.load_model(model)
    s.separate(inp)

def latest(kw):
    files = glob.glob(os.path.join(out_dir, "**", "*.wav"), recursive=True)
    hits = [f for f in files if kw in os.path.basename(f).lower()]
    if not hits: return None
    f = max(hits, key=os.path.getmtime)
    print(f"✅ {kw}: {f}")
    return f

def full_pipeline():
    try:
        root.destroy()
        run_model(M_VOCALS, src)
        v = latest("vocals")
        if v: run_model(M_DEVERB, v)
        run_model(M_INST, src)
        inst = latest("instrumental")
        if inst:
            run_model(M_DEMUCS, inst)
            drums = latest("drums")
            if drums:
                run_model(M_DRUMS, drums)
                sn = latest("snare")
                if sn: run_model(M_DEVERB, sn)
        os.system("afplay /System/Library/Sounds/Glass.aiff")
    except Exception as e:
        print(f"💥 {e}"); import traceback; traceback.print_exc()
    finally: sys.exit(0)

def vocals_only():
    try:
        root.destroy()
        run_model(M_VOCALS, src)
        v = latest("vocals")
        if v: run_model(M_DEVERB, v)
        os.system("afplay /System/Library/Sounds/Glass.aiff")
    finally: sys.exit(0)

def inst_only():
    try:
        root.destroy()
        run_model(M_INST, src)
        inst = latest("instrumental")
        if inst:
            run_model(M_DEMUCS, inst)
            drums = latest("drums")
            if drums:
                run_model(M_DRUMS, drums)
                sn = latest("snare")
                if sn: run_model(M_DEVERB, sn)
        os.system("afplay /System/Library/Sounds/Glass.aiff")
    finally: sys.exit(0)

root = tk.Tk(); root.title("UVR Extraction Master"); root.geometry("320x250")
root.attributes('-topmost', True)
pid = os.getpid()
os.system(f'''/usr/bin/osascript -e 'tell app "System Events" to set frontmost of every process whose unix id is {pid} to true' ''')
root.lift(); root.focus_force()
tk.Label(root, text="Select Pipeline Mode:", font=("Arial", 14, "bold")).pack(pady=15)
tk.Button(root, text="🎤 Vocals (Strip & Clean)", command=vocals_only, width=28, pady=5).pack(pady=5)
tk.Button(root, text="🎸 Inst (Strip, Split & Clean Drums)", command=inst_only, width=28, pady=5).pack(pady=5)
tk.Button(root, text="🔥 FULL PIPELINE (Both)", command=full_pipeline, width=28, pady=5).pack(pady=5)
root.mainloop()