"""Voz en off con Gemini TTS (acento argentino) → WAV 48 kHz mono.

La clave se lee de marketing/videos/.env (GEMINI_DEMO_API_KEY); nunca se imprime.
Uso:
  python scripts/tts_gemini.py <salida.wav> --voice Kore --style "..." --text "..."
  python scripts/tts_gemini.py <salida.wav> --voice Kore --style "..." --text-file guion.txt
"""

import argparse
import base64
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request

# Las claves van en marketing/videos/.env (ignorado por git), nunca en el repo.
ENV = os.path.join(os.path.dirname(__file__), "..", ".env")
MODELS = ["gemini-3.8-flash-tts", "gemini-2.5-pro-preview-tts", "gemini-2.5-flash-preview-tts"]


def api_key(nombre: str = "GEMINI_DEMO_API_KEY") -> str:
    with open(ENV, encoding="utf-8") as f:
        for line in f:
            if line.startswith(nombre + "="):
                return line.split("=", 1)[1].strip().strip('"').strip("'")
    sys.exit(f"No encontré {nombre} en marketing/videos/.env")


def synth_openrouter(prompt: str, voice: str, model: str) -> bytes:
    """El MISMO modelo y la misma voz, por OpenRouter: para cuando el plan gratis de Gemini se agota (429).
    No es un plan B con otra voz: es otra puerta al mismo modelo."""
    import io
    import wave

    body = {"model": f"google/{model}", "input": prompt, "voice": voice, "response_format": "wav"}
    req = urllib.request.Request(
        "https://openrouter.ai/api/v1/audio/speech",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "Authorization": f"Bearer {api_key('OPENROUTER_API_KEY')}"},
    )
    with urllib.request.urlopen(req, timeout=180) as r:
        w = wave.open(io.BytesIO(r.read()))
    assert w.getframerate() == 24000 and w.getsampwidth() == 2 and w.getnchannels() == 1, "OpenRouter devolvió otro formato de audio"
    return w.readframes(w.getnframes())


def synth(text: str, voice: str, style: str, model: str) -> bytes:
    # Formato de "notas de dirección" + TRANSCRIPT: así el modelo no lee las instrucciones en voz alta.
    prompt = (
        "# AUDIO PROFILE\n"
        f"{style}\n\n"
        "### DIRECTOR'S NOTES\n"
        "Only speak the text under TRANSCRIPT. Never read these notes aloud. "
        "Read the transcript exactly once, from start to end, then stop. Do not repeat any sentence.\n\n"
        "#### TRANSCRIPT\n"
        f"{text}"
        if style
        else text
    )
    body = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "responseModalities": ["AUDIO"],
            "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}},
        },
    }
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={"Content-Type": "application/json", "x-goog-api-key": api_key()})
    try:
        with urllib.request.urlopen(req, timeout=180) as r:
            d = json.load(r)
    except urllib.error.HTTPError as e:
        if e.code != 429:
            raise
        print("   Gemini sin cupo hoy: mismo modelo por OpenRouter")
        return synth_openrouter(prompt, voice, model)
    part = d["candidates"][0]["content"]["parts"][0]["inlineData"]
    return base64.b64decode(part["data"])  # PCM 16-bit, 24 kHz, mono


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--voice", default="Kore")
    p.add_argument("--style", default="")
    p.add_argument("--text")
    p.add_argument("--text-file")
    p.add_argument("--model", default=MODELS[0])
    a = p.parse_args()
    text = a.text if a.text else open(a.text_file, encoding="utf-8").read()

    pcm = None
    for model in [a.model] + [m for m in MODELS if m != a.model]:
        for attempt in range(3):
            try:
                pcm = synth(text, a.voice, a.style, model)
                break
            except urllib.error.HTTPError as e:
                msg = e.read().decode(errors="replace")[:300]
                print(f"[{model}] HTTP {e.code}: {msg}", file=sys.stderr)
                if e.code in (429, 500, 503):
                    time.sleep(6 * (attempt + 1))
                    continue
                break
            except Exception as e:  # noqa: BLE001
                print(f"[{model}] {e}", file=sys.stderr)
                time.sleep(3)
        if pcm:
            print(f"modelo: {model}", file=sys.stderr)
            break
    if not pcm:
        sys.exit("No se pudo generar la voz")

    with tempfile.NamedTemporaryFile(suffix=".pcm", delete=False) as t:
        t.write(pcm)
        raw = t.name
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", "24000", "-ac", "1", "-i", raw, "-ar", "48000", a.out], check=True)
    os.unlink(raw)
    print(a.out)


if __name__ == "__main__":
    main()
