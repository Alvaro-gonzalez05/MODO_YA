"""Arma la voz en off de un video a partir de un guion por escenas (Gemini TTS + tiempos por palabra).

Entrada: un JSON
  {
    "voice": "Kore", "style": "...", "out": "<carpeta en public>",
    "lead": 0.35,                       # silencio antes de la primera frase
    "scenes": [ {"id": "gancho", "text": "Te *chocaron*. Respirá.", "pause": 0.3}, ... ]
  }
  - *palabra* marca palabras clave (se resaltan en los subtítulos; no cambian la voz).
  - "pause": silencio después de la escena (por defecto 0.22 s).

Salida en <out>/:
  vo.wav   voz completa, 48 kHz mono, a -16 LUFS
  vo.json  {total, scenes:[{id,start,end}], words:[{w,start,end,k,scene}]}  (segundos)

Cada frase se cachea por (voz, estilo, texto): volver a correr solo regenera lo que cambió.
Uso: D:\\cache\\venv-whisper\\Scripts\\python.exe scripts/vo_build.py vo/agv-15.json
"""

import hashlib
import json
import os
import re
import subprocess
import sys

os.environ.setdefault("HF_HOME", r"D:\cache\huggingface")
sys.stdout.reconfigure(encoding="utf-8")

import numpy as np  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from tts_gemini import synth  # noqa: E402

SR = 48000
# En D: porque el C: de esta máquina está lleno.
CACHE = "D:/cache/vo-cache"


def load(wav: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", wav, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).copy()


def letters(s: str) -> str:
    return re.sub(r"[^\wáéíóúüñ]", "", s.lower())


def align(script_words: list[str], whisper_words: list[tuple[str, float, float]], dur: float) -> list[tuple[float, float]]:
    """Alineación palabra por palabra (difflib): las palabras que coinciden toman el tiempo exacto de whisper;
    los tramos distintos se reparten entre sus vecinos. Así no se "corre" el tiempo en los bordes de escena."""
    import difflib

    if not whisper_words:
        return align_letters(script_words, whisper_words, dur)
    a = [letters(w) for w in script_words]
    b = [letters(w) for w, _, _ in whisper_words]
    out: list[tuple[float, float] | None] = [None] * len(a)
    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == "equal":
            for k in range(i2 - i1):
                _, s, e = whisper_words[j1 + k]
                out[i1 + k] = (s, e)
        elif tag == "replace":
            s0, e0 = whisper_words[j1][1], whisper_words[j2 - 1][2]
            L = [max(1, len(x)) for x in a[i1:i2]]
            tot, acc = sum(L), 0
            for k, l in enumerate(L):
                out[i1 + k] = (s0 + (e0 - s0) * acc / tot, s0 + (e0 - s0) * (acc + l) / tot)
                acc += l
    # palabras del guion que whisper no oyó: entre la anterior y la siguiente
    for i in range(len(out)):
        if out[i] is None:
            prev = next((out[k][1] for k in range(i - 1, -1, -1) if out[k]), 0.0)
            nxt = next((out[k][0] for k in range(i + 1, len(out)) if out[k]), prev + 0.25)
            out[i] = (prev, max(prev + 0.08, min(nxt, prev + 0.3)))
    return [x for x in out if x is not None]


def align_letters(script_words: list[str], whisper_words: list[tuple[str, float, float]], dur: float) -> list[tuple[float, float]]:
    """Reparte los tiempos de whisper sobre las palabras del guion por posición de letras (tolera diferencias)."""
    if not whisper_words:
        n = len(script_words)
        return [(dur * i / n, dur * (i + 1) / n) for i in range(n)]
    # mapa letra → tiempo según whisper
    xs, ts = [0.0], [whisper_words[0][1]]
    acc = 0
    for w, s, e in whisper_words:
        L = max(1, len(letters(w)))
        xs += [acc + 0.001, acc + L]
        ts += [s, e]
        acc += L
    xs = np.array(xs) / acc
    ts = np.array(ts)
    total = sum(max(1, len(letters(w))) for w in script_words)
    out, acc = [], 0
    for w in script_words:
        L = max(1, len(letters(w)))
        a, b = acc / total, (acc + L) / total
        out.append((float(np.interp(a, xs, ts)), float(np.interp(b, xs, ts))))
        acc += L
    return out


def tts_once(text: str, voice: str, style: str, model: str) -> str:
    """Una sola llamada (cacheada) para todo el guion: el plan gratis de Gemini da 10 pedidos por día por modelo."""
    os.makedirs(CACHE, exist_ok=True)
    h = hashlib.sha1(f"once|{model}|{voice}|{style}|{text}".encode()).hexdigest()[:16]
    wav = os.path.join(CACHE, f"{h}.wav")
    if os.path.exists(wav):
        return wav
    # Un solo modelo y sin plan B: si se cae a otro modelo la voz cambia, y que
    # suene igual en todos los videos importa más que tenerlo hoy.
    pcm, last = None, ""
    for _ in range(3):
        try:
            pcm = synth(text, voice, style, model)
            break
        except Exception as e:  # noqa: BLE001
            last = str(e)
    if not pcm:
        sys.exit(f"TTS falló con {model}: {last}")
    raw = wav + ".pcm"
    open(raw, "wb").write(pcm)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", "24000", "-ac", "1", "-i", raw, "-ar", str(SR), wav], check=True)
    os.unlink(raw)
    return wav


def trim_silence(a: np.ndarray, thr_db: float = -42.0, keep: float = 0.04) -> np.ndarray:
    hop = int(0.01 * SR)
    rms = np.array([np.sqrt((a[i:i + hop] ** 2).mean() + 1e-12) for i in range(0, max(1, len(a) - hop), hop)])
    on = np.where(20 * np.log10(rms) > thr_db)[0]
    if not len(on):
        return a
    s = max(0, on[0] * hop - int(keep * SR))
    e = min(len(a), (on[-1] + 1) * hop + int(keep * SR))
    return a[s:e]


def main_one_take(spec: dict, out: str) -> None:
    """Todo el guion en UNA toma; se corta por escenas con los tiempos de whisper y se arman las pausas."""
    from faster_whisper import WhisperModel

    model = WhisperModel("medium", device="cpu", compute_type="int8")
    scenes = spec["scenes"]
    cleans = [sc["text"].replace("*", "") for sc in scenes]
    full = "\n\n".join(cleans)
    wav = tts_once(full, spec["voice"], spec["style"], spec.get("model", "gemini-3.1-flash-tts-preview"))
    a = load(wav)
    segs, _ = model.transcribe(a[:: SR // 16000].astype(np.float32), language="es", word_timestamps=True, condition_on_previous_text=False)
    ww = [(w.word.strip(), w.start, w.end) for s in segs for w in s.words]
    want = sum(len(letters(c)) for c in cleans)
    # si repitió algo al final, se corta donde ya dijo todo el guion
    acc, cut_i = 0, len(ww)
    for i, (w, _, _) in enumerate(ww):
        acc += len(letters(w))
        if acc >= want * 0.98:
            cut_i = i + 1
            break
    ratio = sum(len(letters(w)) for w, _, _ in ww) / max(1, want)
    if ratio > 1.15:
        print(f"   la toma tenía texto de más (x{ratio:.2f}): se recorta la repetición")
    ww = ww[:cut_i]
    toks_all, keys_all, owner = [], [], []
    for si, sc in enumerate(scenes):
        clean_toks = cleans[si].split()
        raw_toks = sc["text"].split()
        toks_all += clean_toks
        keys_all += [bool(re.match(r"^\W*\*", t)) or bool(re.search(r"\*\W*$", t)) for t in raw_toks]
        owner += [si] * len(clean_toks)
    times = align(toks_all, ww, len(a) / SR)
    # bordes de escena: mitad del silencio entre la última palabra de una y la primera de la siguiente
    first = {si: min(i for i, o in enumerate(owner) if o == si) for si in range(len(scenes))}
    last = {si: max(i for i, o in enumerate(owner) if o == si) for si in range(len(scenes))}
    bounds = [0.0]
    for si in range(len(scenes) - 1):
        bounds.append((times[last[si]][1] + times[first[si + 1]][0]) / 2)
    bounds.append(min(len(a) / SR, times[last[len(scenes) - 1]][1] + 0.35))
    lead = float(spec.get("lead", 0.35))
    pieces = [np.zeros(int(lead * SR), np.float32)]
    t = lead
    out_scenes, words = [], []
    for si, sc in enumerate(scenes):
        s0, s1 = bounds[si], bounds[si + 1]
        chunk = a[int(s0 * SR):int(s1 * SR)]
        # recorte de silencio de esta escena, y cuánto se corrió el arranque
        hop = int(0.01 * SR)
        rms = np.array([np.sqrt((chunk[i:i + hop] ** 2).mean() + 1e-12) for i in range(0, max(1, len(chunk) - hop), hop)])
        on = np.where(20 * np.log10(rms) > -42)[0]
        cs = max(0, on[0] * hop - int(0.04 * SR)) if len(on) else 0
        ce = min(len(chunk), (on[-1] + 1) * hop + int(0.06 * SR)) if len(on) else len(chunk)
        piece = chunk[cs:ce]
        shift = t - (s0 + cs / SR)
        dur = len(piece) / SR
        for i in range(first[si], last[si] + 1):
            st, en = times[i]
            # whisper tiende a estirar los finales: se acota cada palabra a su escena
            st = min(max(st + shift, t), t + dur - 0.06)
            en = min(max(en + shift, st + 0.06), t + dur)
            words.append({"w": toks_all[i], "start": round(st, 3), "end": round(en, 3), "k": keys_all[i], "scene": sc["id"]})
        out_scenes.append({"id": sc["id"], "start": round(t, 3), "end": round(t + dur, 3)})
        pieces.append(piece)
        pause = float(sc.get("pause", 0.22))
        pieces.append(np.zeros(int(pause * SR), np.float32))
        print(f"{sc['id']:>12}  {dur:5.2f}s  {cleans[si][:70]}")
        t += dur + pause
    finish(np.concatenate(pieces), out, t, out_scenes, words)


def finish(full: np.ndarray, out: str, t: float, scenes: list, words: list) -> None:
    tmp = os.path.join(out, "vo-raw.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", tmp], input=full.tobytes(), check=True)
    meas = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", tmp, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True, encoding="utf-8", errors="replace").stderr
    lufs = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", meas)[-1])
    gain = -16.0 - lufs
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-af", f"highpass=f=70,volume={gain:.2f}dB,alimiter=limit=0.79:level=disabled", "-ar", str(SR), os.path.join(out, "vo.wav")], check=True)
    os.unlink(tmp)
    json.dump({"total": round(t, 3), "scenes": scenes, "words": words}, open(os.path.join(out, "vo.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"total {t:.2f}s → {out}")


def main() -> None:
    """Todo el guion en una sola toma: por escena, cada frase salía con otra voz."""
    spec_path = sys.argv[1]
    comun = os.path.join(os.path.dirname(os.path.abspath(spec_path)), "_voz.json")
    spec = {**json.load(open(comun, encoding="utf-8")), **json.load(open(spec_path, encoding="utf-8"))}
    out = spec["out"] if os.path.isabs(spec["out"]) else os.path.join(os.path.dirname(os.path.abspath(spec_path)), spec["out"])
    os.makedirs(out, exist_ok=True)
    main_one_take(spec, out)


if __name__ == "__main__":
    main()
