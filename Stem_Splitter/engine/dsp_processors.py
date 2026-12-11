#!/usr/bin/env python3
"""
Precision STFT / HPSS / NMF / Mid-Side DSP Decomposers for Stem Splitter.app.

Migrated from the Audio-to-MIDI Studio engine so all neural + spectral stem
separation lives cleanly inside Stem Splitter.

Provides 4 zero-download local DSP processors:
  - dsp_synth_layers_4   : Synth Sub / Plucks & Arps / Center Lead / Lush Pads
  - dsp_synth_nmf_4      : Unsupervised 4-Voice Wiener NMF Synth Timbral Split
  - dsp_strings_vs_horns : Violin & Bowed Strings vs Brass & Horns
  - dsp_vocal_parts_3    : Center Lead Melody / Upper Harmony / Lower & Wide Doubles
"""
from __future__ import annotations

import os
from typing import Any

import librosa
import numpy as np
import soundfile as sf
from scipy.ndimage import median_filter


DSP_CATALOG = [
    {
        "arch": "DSP / STFT",
        "name": "Multi-Synth 4-Role Decomposer (Sub / Plucks / Lead / Pads)",
        "filename": "dsp_synth_layers_4",
        "stems": ["Synth Sub", "Synth Plucks & Arps", "Synth Lead", "Synth Pads"],
        "downloaded": True,
        "engine": "dsp_processor",
    },
    {
        "arch": "DSP / NMF",
        "name": "Unsupervised 4-Synth Timbral NMF Unmixer",
        "filename": "dsp_synth_nmf_4",
        "stems": ["Synth Voice 1", "Synth Voice 2", "Synth Voice 3", "Synth Voice 4"],
        "downloaded": True,
        "engine": "dsp_processor",
    },
    {
        "arch": "DSP / Formant",
        "name": "Violin & Strings vs Brass & Horns Splitter",
        "filename": "dsp_strings_vs_horns",
        "stems": ["Violin & Strings", "Horns & Brass"],
        "downloaded": True,
        "engine": "dsp_processor",
    },
    {
        "arch": "DSP / M-S",
        "name": "3-Part Vocal Harmony & Stereo Stack Splitter",
        "filename": "dsp_vocal_parts_3",
        "stems": ["Center Melody", "Upper Harmony", "Lower & Wide Doubles"],
        "downloaded": True,
        "engine": "dsp_processor",
    },
]

DSP_IDS = {item["filename"] for item in DSP_CATALOG}

ENSEMBLE_CATALOG = [
    {
        "arch": "Ensemble",
        "name": "Instrumental Clean Ensemble (Fv7z + Resurrection Inst, Max-Spec)",
        "filename": "ensemble:instrumental_clean",
        "stems": ["Instrumental", "Vocals"],
        "downloaded": False,
        "engine": "ensemble_preset",
    },
    {
        "arch": "Ensemble",
        "name": "Instrumental Full Ensemble (v1e+ + Becruily Inst, SOTA SDR 17.55)",
        "filename": "ensemble:instrumental_full",
        "stems": ["Instrumental", "Vocals"],
        "downloaded": False,
        "engine": "ensemble_preset",
    },
    {
        "arch": "Ensemble",
        "name": "Vocal Balanced Ensemble (Resurrection + Big Beta 6X)",
        "filename": "ensemble:vocal_balanced",
        "stems": ["Vocals", "Instrumental"],
        "downloaded": False,
        "engine": "ensemble_preset",
    },
    {
        "arch": "Ensemble",
        "name": "Vocal Clean Ensemble (Revive V2 + FT2 Bleedless)",
        "filename": "ensemble:vocal_clean",
        "stems": ["Vocals", "Instrumental"],
        "downloaded": False,
        "engine": "ensemble_preset",
    },
    {
        "arch": "Ensemble",
        "name": "Vocal RVC Ensemble (Big Beta 6X + Gabox FV4 for AI Voice)",
        "filename": "ensemble:vocal_rvc",
        "stems": ["Vocals", "Instrumental"],
        "downloaded": False,
        "engine": "ensemble_preset",
    },
    {
        "arch": "Ensemble",
        "name": "Karaoke 3x Ensemble (Aufr33 + Gabox V2 + Becruily, Lead vs Backing)",
        "filename": "ensemble:karaoke",
        "stems": ["Vocals", "Instrumental"],
        "downloaded": False,
        "engine": "ensemble_preset",
    },
]


def _ensure_stereo_float32(samples: np.ndarray) -> np.ndarray:
    """Return shape `(2, N)` float32 audio array."""
    arr = np.asarray(samples, dtype=np.float32)
    if arr.ndim == 1:
        return np.stack([arr, arr], axis=0)
    if arr.shape[0] == 2 and arr.shape[1] != 2:
        return arr
    if arr.shape[1] == 2:
        return arr.T.copy()
    mono = np.mean(arr, axis=-1, dtype=np.float32)
    return np.stack([mono, mono], axis=0)


def _write_stem(output_dir: str, filename_base: str, stereo: np.ndarray, sr: int, fmt: str = "WAV") -> str:
    os.makedirs(output_dir, exist_ok=True)
    peak = float(np.max(np.abs(stereo))) if stereo.size else 0.0
    out = stereo.T
    if peak > 0.99:
        out = out * (0.98 / peak)
    ext = "flac" if fmt.upper() == "FLAC" else "wav"
    subtype = "PCM_24"
    path = os.path.join(output_dir, f"{filename_base}.{ext}")
    sf.write(path, out, sr, subtype=subtype)
    return path


def _wiener_mask_stereo(
    stft_l: np.ndarray,
    stft_r: np.ndarray,
    weights: list[np.ndarray],
    n_length: int,
    hop_length: int = 512,
) -> list[np.ndarray]:
    """Apply soft Wiener masks across `(freq, frames)` to stereo STFTs so stems sum cleanly back to input."""
    eps = 1e-8
    stacked = np.stack([np.maximum(0.0, w) for w in weights], axis=0)
    denom = np.sum(stacked, axis=0, keepdims=True) + eps
    masks = stacked / denom

    outputs: list[np.ndarray] = []
    for idx in range(masks.shape[0]):
        m = masks[idx]
        y_l = librosa.istft(stft_l * m, hop_length=hop_length, length=n_length)
        y_r = librosa.istft(stft_r * m, hop_length=hop_length, length=n_length)
        outputs.append(np.stack([y_l.astype(np.float32), y_r.astype(np.float32)], axis=0))
    return outputs


def run_dsp_processor(
    input_path: str,
    output_dir: str,
    processor_id: str,
    song: str,
    fmt: str = "WAV",
    params: dict[str, Any] | None = None,
) -> list[tuple[str, str, str]]:
    """
    Run one of the surgical spectral/NMF/Mid-Side decomposers.
    Returns list of `(output_path, display_tag, stem_key)` matching `stem_engine.py`.
    """
    raw, sr = sf.read(input_path, dtype="float32", always_2d=True)
    stereo = _ensure_stereo_float32(raw)
    n_samples = stereo.shape[1]
    if n_samples < 1024:
        out_p = _write_stem(output_dir, f"{song}_(Audio Stem)", stereo, sr, fmt)
        return [(out_p, "Audio Stem", "pass_through")]

    n_fft = 2048
    hop = 512
    stft_l = librosa.stft(stereo[0], n_fft=n_fft, hop_length=hop)
    stft_r = librosa.stft(stereo[1], n_fft=n_fft, hop_length=hop)
    mid_stft = 0.5 * (stft_l + stft_r)
    side_stft = 0.5 * (stft_l - stft_r)
    mag = 0.5 * (np.abs(stft_l) + np.abs(stft_r))
    freqs = librosa.fft_frequencies(sr=sr, n_fft=n_fft)[:, None]

    if processor_id == "dsp_synth_layers_4":
        w_sub = mag * np.clip((165.0 - freqs) / 65.0, 0.0, 1.0)
        high_gate = np.clip((freqs - 135.0) / 65.0, 0.0, 1.0)
        mag_upper = mag * high_gate

        harm_mag, perc_mag = librosa.decompose.hpss(mag_upper, kernel_size=(17, 17), margin=1.35)
        w_plucks = perc_mag * 1.25

        mid_mag = np.abs(mid_stft) * high_gate
        side_mag = np.abs(side_stft) * high_gate
        center_ratio = mid_mag / (mid_mag + side_mag + 1e-7)

        smooth_freq = median_filter(harm_mag, size=(15, 1))
        harmonic_prominence = np.maximum(0.0, harm_mag - 0.85 * smooth_freq)
        lead_band = np.clip((freqs - 220.0) / 180.0, 0.0, 1.0) * np.clip((7500.0 - freqs) / 2500.0, 0.25, 1.0)

        w_lead = (harmonic_prominence * 1.6 + 0.35 * harm_mag) * (center_ratio ** 1.4) * lead_band
        w_pads = harm_mag * (0.45 + 1.35 * (1.0 - center_ratio)) + smooth_freq * 0.65

        stems_audio = _wiener_mask_stereo(stft_l, stft_r, [w_sub, w_plucks, w_lead, w_pads], n_samples, hop)
        specs = [
            ("synth_sub", "Synth Sub", stems_audio[0]),
            ("synth_plucks_arps", "Synth Plucks & Arps", stems_audio[1]),
            ("synth_lead", "Synth Lead", stems_audio[2]),
            ("synth_pads_chords", "Synth Pads", stems_audio[3]),
        ]
        return [
            (_write_stem(output_dir, f"{song}_({lbl})_dsp", aud, sr, fmt), lbl, key)
            for key, lbl, aud in specs
        ]

    if processor_id == "dsp_synth_nmf_4":
        n_comp = int((params or {}).get("n_components", 4))
        n_comp = max(2, min(6, n_comp))
        mag_comp = np.power(mag + 1e-7, 0.75)
        W, H = librosa.decompose.decompose(mag_comp, n_components=n_comp, sort=True)
        centroids: list[tuple[float, int]] = []
        f_vec = freqs[:, 0]
        for k in range(n_comp):
            col = W[:, k]
            c_hz = float(np.sum(f_vec * col) / (np.sum(col) + 1e-8))
            centroids.append((c_hz, k))
        centroids.sort(key=lambda item: item[0])

        weights = []
        labels = []
        role_hints = ["Low", "Mid-Chord", "Lead", "Bright-Air", "Bell-Arp", "Shimmer"]
        for rank, (c_hz, k) in enumerate(centroids):
            comp_mag = np.power(np.maximum(0.0, np.outer(W[:, k], H[k, :])), 1.0 / 0.75)
            weights.append(comp_mag)
            hint = role_hints[min(rank, len(role_hints) - 1)]
            tag = f"Synth {rank + 1} {hint} {int(round(c_hz))}Hz"
            labels.append((f"synth_voice_{rank + 1}", tag))

        stems_audio = _wiener_mask_stereo(stft_l, stft_r, weights, n_samples, hop)
        return [
            (_write_stem(output_dir, f"{song}_({lbl})_nmf", aud, sr, fmt), lbl, key)
            for (key, lbl), aud in zip(labels, stems_audio)
        ]

    if processor_id == "dsp_strings_vs_horns":
        harm_mag, perc_mag = librosa.decompose.hpss(mag, kernel_size=(13, 19), margin=1.2)
        brass_formant = np.exp(-0.5 * ((np.log2(np.maximum(80.0, freqs)) - np.log2(1150.0)) / 1.15) ** 2)
        string_sheen = np.clip((freqs - 2200.0) / 2200.0, 0.15, 1.0) + 0.35 * np.clip((350.0 - freqs) / 250.0, 0.0, 1.0)

        flux = np.maximum(0.0, np.diff(mag, axis=1, prepend=mag[:, :1]))
        attack_env = median_filter(flux, size=(1, 5))

        mid_mag = np.abs(mid_stft)
        side_mag = np.abs(side_stft)
        stereo_width = side_mag / (mid_mag + side_mag + 1e-7)

        w_horns = (0.75 * harm_mag * brass_formant) + (1.45 * perc_mag * brass_formant) + (1.2 * attack_env * brass_formant)
        w_strings = harm_mag * string_sheen * (0.65 + 0.85 * stereo_width) + 0.25 * harm_mag * (1.0 - brass_formant)

        stems_audio = _wiener_mask_stereo(stft_l, stft_r, [w_strings, w_horns], n_samples, hop)
        return [
            (_write_stem(output_dir, f"{song}_(Violin & Strings)_dsp", stems_audio[0], sr, fmt), "Violin & Strings", "strings_violin"),
            (_write_stem(output_dir, f"{song}_(Horns & Brass)_dsp", stems_audio[1], sr, fmt), "Horns & Brass", "horns_brass"),
        ]

    if processor_id == "dsp_vocal_parts_3":
        mid_mag = np.abs(mid_stft)
        side_mag = np.abs(side_stft)
        center_focus = mid_mag / (mid_mag + side_mag + 1e-7)

        high_vocal_band = np.clip((freqs - 520.0) / 350.0, 0.0, 1.0)
        low_vocal_band = np.clip((680.0 - freqs) / 350.0, 0.0, 1.0)

        w_center = mag * (center_focus ** 2.2)
        side_rem = mag * (1.0 - (center_focus ** 2.0))
        w_high_harm = side_rem * high_vocal_band + 0.22 * mag * high_vocal_band * (1.0 - center_focus)
        w_low_doubles = side_rem * (0.45 + low_vocal_band) + 0.25 * side_mag

        stems_audio = _wiener_mask_stereo(stft_l, stft_r, [w_center, w_high_harm, w_low_doubles], n_samples, hop)
        return [
            (_write_stem(output_dir, f"{song}_(Center Melody)_dsp", stems_audio[0], sr, fmt), "Center Melody", "vocal_center_lead"),
            (_write_stem(output_dir, f"{song}_(Upper Harmony)_dsp", stems_audio[1], sr, fmt), "Upper Harmony", "vocal_high_harmony"),
            (_write_stem(output_dir, f"{song}_(Lower & Wide Doubles)_dsp", stems_audio[2], sr, fmt), "Lower & Wide Doubles", "vocal_low_harmony_doubles"),
        ]

    raise ValueError(f"Unknown DSP processor '{processor_id}'.")
