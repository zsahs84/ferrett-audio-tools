#!/usr/bin/env python3
"""
Stem Splitter engine - the separation back end for Stem Splitter.app.

Generalises auto_uvr.py: instead of three hard-coded chains, it runs any
pipeline described in pipelines.json (a list of "run model X on stem Y" steps).

  stem_engine.py list    [--pipelines F] [--model-dir D]        -> JSON on stdout
  stem_engine.py catalog [--model-dir D]                        -> JSON on stdout
  stem_engine.py run     --input FILE (--pipeline ID | --model M)
                         [--output-dir D] [--format WAV|FLAC] [--device mps|cpu]

`run` streams one event per line on stdout, prefixed with "@@" and followed by
JSON (plan, step, output, skip, step_failed, step_done, done). Library logging
and tqdm progress bars go to stderr untouched - the app parses "NN%|" from
there for the per-step progress bar.

Requires the `audio-separator` package (UVR5 models) and `demucs` installed in
the python running this script.
"""
import argparse
import gc
import glob
import importlib.util
import json
import logging
import os
import platform
import re
import shutil
import signal
import subprocess
import sys
import time
import traceback

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
DEFAULT_PIPELINES = os.path.join(HERE, "pipelines.json")
DEFAULT_MODEL_DIR = os.path.expanduser("~/Library/Application Support/Stem Splitter/Models")

try:
    from dsp_processors import DSP_CATALOG, DSP_IDS, ENSEMBLE_CATALOG, run_dsp_processor
except ImportError:
    DSP_CATALOG, DSP_IDS, ENSEMBLE_CATALOG = [], set(), []
    run_dsp_processor = None

_current_child = None  # demucs subprocess, so SIGTERM can take it down too


# --------------------------------------------------------------------------- utils

def emit(kind, **fields):
    fields["type"] = kind
    sys.stdout.write("@@" + json.dumps(fields) + "\n")
    sys.stdout.flush()


def setup_env():
    # A Finder-launched .app gets a bare PATH; ffmpeg lives in Homebrew.
    extra = ["/opt/homebrew/bin", "/usr/local/bin"]
    os.environ["PATH"] = os.pathsep.join([os.environ.get("PATH", "")] + extra)
    os.environ.setdefault("PYTORCH_MPS_HIGH_WATERMARK_RATIO", "0.0")
    os.environ.setdefault("PYTORCH_ENABLE_MPS_FALLBACK", "1")
    # Point OpenSSL at certifi's CA bundle instead of disabling verification.
    # This is what makes model downloads work on Pythons without system certs.
    try:
        import certifi
        os.environ.setdefault("SSL_CERT_FILE", certifi.where())
        os.environ.setdefault("REQUESTS_CA_BUNDLE", certifi.where())
    except ImportError:
        pass


def load_pipelines(path):
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)
    return data.get("pipelines", [])


def is_dsp_step(step):
    return step.get("engine") == "dsp_processor" or step.get("model") in DSP_IDS


def is_ensemble_step(step):
    m = step.get("model") or ""
    return step.get("engine") == "ensemble_preset" or m.startswith("ensemble:")


def ensemble_preset_name(model):
    return model.split(":", 1)[1] if model.startswith("ensemble:") else model


def uses_demucs_cli(model):
    # Bare names (htdemucs_6s, htdemucs_ft) go through the demucs CLI so output
    # keeps the <model>/<song>/<stem>.wav layout Autoproject setup looks for.
    # Catalog entries with an extension (htdemucs_6s.yaml) go through audio-separator.
    if model in DSP_IDS or model.startswith("ensemble:"):
        return False
    return "." not in model


def torch_hub_checkpoints():
    home = os.environ.get("TORCH_HOME") or os.path.join(
        os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "torch")
    return os.path.join(home, "hub", "checkpoints")


def demucs_downloaded(name):
    spec = importlib.util.find_spec("demucs")
    if not spec or not spec.origin:
        return False
    remote = os.path.join(os.path.dirname(spec.origin), "remote", name + ".yaml")
    try:
        with open(remote) as f:
            text = f.read()
    except OSError:
        return False
    m = re.search(r"models:\s*\[([^\]]*)\]", text)
    sigs = re.findall(r"[0-9a-f]{8}", m.group(1)) if m else []
    hub = torch_hub_checkpoints()
    return bool(sigs) and all(glob.glob(os.path.join(hub, f"{s}-*.th")) for s in sigs)


def model_downloaded(model, model_dir, engine=None):
    if engine == "dsp_processor" or model in DSP_IDS:
        return True
    if engine == "ensemble_preset" or model.startswith("ensemble:"):
        return False
    if uses_demucs_cli(model):
        return demucs_downloaded(model)
    return os.path.exists(os.path.join(model_dir, model))


TAG = re.compile(r"\(([^()]+)\)")


def stem_tag(path):
    """'song_(Vocals)_model..._(No Reverb)_UVR.wav' -> 'No Reverb' (newest tag wins)."""
    base = os.path.splitext(os.path.basename(path))[0]
    tags = TAG.findall(base)
    return tags[-1].strip() if tags else base


def free_memory():
    gc.collect()
    try:
        import torch
        if torch.backends.mps.is_available():
            torch.mps.empty_cache()
    except Exception:
        pass


# --------------------------------------------------------------------------- engines

def run_separator(model, inp, opts, rename, song, is_ensemble=False):
    from audio_separator.separator import Separator

    sep_kwargs = dict(
        log_level=logging.INFO,
        model_file_dir=opts.model_dir,
        output_dir=opts.output_dir,
        output_format=opts.format,
        normalization_threshold=0.9,
    )
    if is_ensemble:
        sep_kwargs["ensemble_preset"] = ensemble_preset_name(model)
    sep = Separator(**sep_kwargs)
    if is_ensemble:
        sep.load_model()
    else:
        sep.load_model(model_filename=model)
    custom = {k: v.replace("{name}", song) for k, v in rename.items()} if rename else None
    files = sep.separate(inp, custom_output_names=custom)
    del sep
    free_memory()

    out = []
    reverse = {v.lower(): k for k, v in (custom or {}).items()}
    for f in files:
        p = f if os.path.isabs(f) else os.path.join(opts.output_dir, f)
        base = os.path.splitext(os.path.basename(p))[0].lower()
        out.append((p, stem_tag(p), reverse.get(base)))
    return out


def run_demucs(model, inp, opts):
    global _current_child
    started = time.time() - 1
    cmd = [sys.executable, "-O", "-m", "demucs", "-n", model, "-d", opts.device,
           "-o", opts.output_dir]
    if opts.format.upper() == "FLAC":
        cmd.append("--flac")
    cmd.append(inp)
    print("$ " + " ".join(cmd), file=sys.stderr, flush=True)
    _current_child = subprocess.Popen(cmd, stdout=sys.stderr, stderr=sys.stderr)
    code = _current_child.wait()
    _current_child = None
    if code != 0:
        raise RuntimeError(f"Demucs ({model}) exited with code {code}")

    track = os.path.splitext(os.path.basename(inp))[0]
    folder = os.path.join(opts.output_dir, model, track)
    files = sorted(f for f in glob.glob(os.path.join(folder, "*"))
                   if os.path.isfile(f) and os.path.getmtime(f) >= started)
    if not files:
        raise RuntimeError(f"Demucs finished but wrote nothing to {folder}")
    return [(f, os.path.splitext(os.path.basename(f))[0].capitalize(), None) for f in files]


# --------------------------------------------------------------------------- commands

def cmd_list(a):
    pipes = load_pipelines(a.pipelines)
    for p in pipes:
        for s in p.get("steps", []):
            if is_dsp_step(s):
                s["engine"] = "dsp_processor"
            elif is_ensemble_step(s):
                s["engine"] = "ensemble_preset"
            else:
                s["engine"] = "demucs" if uses_demucs_cli(s["model"]) else "separator"
            s["downloaded"] = model_downloaded(s["model"], a.model_dir, s.get("engine"))
    print(json.dumps({
        "python": platform.python_version(),
        "executable": sys.executable,
        "has_separator": importlib.util.find_spec("audio_separator") is not None,
        "has_demucs": importlib.util.find_spec("demucs") is not None,
        "has_ffmpeg": shutil.which("ffmpeg") is not None,
        "model_dir": a.model_dir,
        "pipelines_file": a.pipelines,
        "pipelines": pipes,
    }))


def cmd_catalog(a):
    from audio_separator.separator import Separator
    sep = Separator(log_level=logging.WARNING, model_file_dir=a.model_dir, info_only=True)
    rows = list(DSP_CATALOG) + list(ENSEMBLE_CATALOG)
    for arch, models in sep.list_supported_model_files().items():
        for friendly, info in models.items():
            if not isinstance(info, dict):
                continue
            fn = info.get("filename")
            if not fn:
                continue
            rows.append({
                "arch": arch,
                "name": friendly,
                "filename": fn,
                "stems": info.get("stems") or [],
                "downloaded": os.path.exists(os.path.join(a.model_dir, fn)),
            })
    print(json.dumps(rows))


def _resolve_stem_input(want, produced):
    """Look up a previously produced stem by exact or normalized key."""
    if want in produced:
        return produced[want]
    norm = re.sub(r"[\s_\-]+", "", want)
    for k, path in produced.items():
        if re.sub(r"[\s_\-]+", "", k) == norm:
            return path
    for k, path in produced.items():
        if want in k or k in want:
            return path
    return None


def cmd_run(a):
    if a.chain_json:
        try:
            chain_steps = json.loads(a.chain_json)
        except json.JSONDecodeError as e:
            emit("error", message=f"Invalid custom chain JSON: {e}")
            return 2
        pipe = {"id": "custom_chain", "name": "Custom Chain", "steps": chain_steps}
    elif a.model:
        step = {"label": f"Run {a.model}", "model": a.model, "input": "source"}
        if a.model in DSP_IDS:
            step["engine"] = "dsp_processor"
        elif a.model.startswith("ensemble:"):
            step["engine"] = "ensemble_preset"
        pipe = {"id": "single", "name": a.model, "steps": [step]}
    else:
        pipe = next((p for p in load_pipelines(a.pipelines) if p["id"] == a.pipeline), None)
        if not pipe:
            emit("error", message=f"Unknown pipeline '{a.pipeline}'")
            return 2

    src = os.path.abspath(a.input)
    if not os.path.isfile(src):
        emit("error", message=f"Input file not found: {src}")
        return 2
    a.output_dir = os.path.abspath(a.output_dir or os.path.join(os.path.dirname(src), "Stems", "UVR"))
    os.makedirs(a.output_dir, exist_ok=True)
    song = os.path.splitext(os.path.basename(src))[0]
    steps = pipe["steps"]

    emit("plan", pipeline=pipe["id"], input=src, output_dir=a.output_dir,
         steps=[{"label": s.get("label") or s["model"], "model": s["model"]} for s in steps])

    produced = {}      # stem key (lower) -> most recent file with that stem
    outputs = []
    failed = 0
    t_all = time.time()

    for i, step in enumerate(steps):
        model = step["model"]
        want = (step.get("input") or "source").strip().lower()
        inp = src if want == "source" else _resolve_stem_input(want, produced)
        if not inp:
            emit("skip", index=i, reason=f"No '{want}' stem from an earlier step")
            continue

        eng = step.get("engine")
        emit("step", index=i, label=step.get("label") or model, model=model, input=inp,
             downloading=not model_downloaded(model, a.model_dir, eng))
        print(f"\n=== Step {i + 1}/{len(steps)}: {model} <- {os.path.basename(inp)}",
              file=sys.stderr, flush=True)
        t0 = time.time()
        try:
            if is_dsp_step(step):
                if run_dsp_processor is None:
                    raise RuntimeError("dsp_processors.py is missing from the engine folder.")
                results = run_dsp_processor(
                    inp, a.output_dir, model, song, fmt=a.format, params=step.get("params")
                )
            elif is_ensemble_step(step):
                results = run_separator(model, inp, a, step.get("rename"), song, is_ensemble=True)
            elif uses_demucs_cli(model):
                results = run_demucs(model, inp, a)
            else:
                results = run_separator(model, inp, a, step.get("rename"), song, is_ensemble=False)
            if not results:
                # audio-separator logs and swallows its own errors, returning [].
                raise RuntimeError("The model produced no files. The log has the details.")
        except Exception as e:
            failed += 1
            traceback.print_exc()
            emit("step_failed", index=i, message=str(e) or e.__class__.__name__)
            continue

        for path, tag, original in results:
            produced[tag.lower()] = path
            if original:
                produced[original.lower()] = path
            outputs.append({"path": path, "stem": tag, "step": i})
            emit("output", path=path, stem=tag, step=i)
        emit("step_done", index=i, seconds=round(time.time() - t0, 1))

    emit("done", outputs=outputs, failed=failed, output_dir=a.output_dir,
         seconds=round(time.time() - t_all, 1))
    return 0 if outputs else 1


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    def common(p):
        p.add_argument("--pipelines", default=DEFAULT_PIPELINES)
        p.add_argument("--model-dir", default=DEFAULT_MODEL_DIR)

    common(sub.add_parser("list"))
    common(sub.add_parser("catalog"))
    r = sub.add_parser("run")
    common(r)
    r.add_argument("--input", required=True)
    g = r.add_mutually_exclusive_group(required=True)
    g.add_argument("--pipeline")
    g.add_argument("--model")
    g.add_argument("--chain-json")
    r.add_argument("--output-dir")
    r.add_argument("--format", default="WAV", choices=["WAV", "FLAC"])
    r.add_argument("--device", default="mps" if platform.machine() == "arm64" else "cpu")

    a = ap.parse_args()
    a.model_dir = os.path.abspath(os.path.expanduser(a.model_dir))
    os.makedirs(a.model_dir, exist_ok=True)
    setup_env()

    if a.cmd == "run":
        # Lead our own process group so the app can stop us and demucs in one kill().
        try:
            os.setpgrp()
        except OSError:
            pass

        def on_term(signum, _frame):
            if _current_child and _current_child.poll() is None:
                _current_child.terminate()
            emit("cancelled")
            os._exit(130)
        signal.signal(signal.SIGTERM, on_term)
        signal.signal(signal.SIGINT, on_term)
        sys.exit(cmd_run(a))
    elif a.cmd == "list":
        cmd_list(a)
    else:
        cmd_catalog(a)


if __name__ == "__main__":
    main()
