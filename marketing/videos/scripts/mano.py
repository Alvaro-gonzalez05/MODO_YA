"""Prepara la mano con el celular (public/ia/mano-celular.jpg) para meterle una captura real adentro.

- El fondo negro pasa a transparente (más oscuro, más transparente).
- La pantalla verde se vuelve un hueco transparente: atrás se pone la captura.
- Escribe src/mapa/mano.json con dónde quedó la pantalla, en fracciones de la imagen.

Uso: D:\\cache\\venv-whisper\\Scripts\\python.exe scripts/mano.py
"""

import json
import os

import numpy as np
from PIL import Image, ImageFilter

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
im = Image.open(os.path.join(RAIZ, "public", "ia", "mano-celular.jpg")).convert("RGB")
a = np.asarray(im).astype(np.int16)
r, g, b = a[..., 0], a[..., 1], a[..., 2]

verde = (g > 140) & (r < 140) & (b < 140) & (g - np.maximum(r, b) > 60)
# se agranda el hueco 3 px: el borde verde que deja el JPEG se nota sobre la captura
verde_img = Image.fromarray((verde * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))
verde = np.asarray(verde_img) > 0

alfa = np.clip((np.maximum(np.maximum(r, g), b) - 10) * 10, 0, 255)
alfa[verde] = 0

ys, xs = np.where(verde)
assert len(xs) > 1000, "No encontré la pantalla verde"
caja = {"x": xs.min() / im.width, "y": ys.min() / im.height, "w": (xs.max() - xs.min() + 1) / im.width, "h": (ys.max() - ys.min() + 1) / im.height, "aspecto": im.width / im.height}

rgba = np.dstack([a.astype(np.uint8), alfa.astype(np.uint8)])
Image.fromarray(rgba, "RGBA").save(os.path.join(RAIZ, "public", "ia", "mano-celular.png"))
json.dump({k: round(v, 4) for k, v in caja.items()}, open(os.path.join(RAIZ, "src", "mapa", "mano.json"), "w"), indent=1)
print(caja)
