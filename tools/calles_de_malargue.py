"""Arma apps/repartidor/assets/calles.json: el mapa que dibuja la navegación.

    python tools/calles_de_malargue.py

Baja de OpenStreetMap las calles, plazas y arroyos de la zona de reparto (15 km
alrededor del centro) y las deja en metros desde la plaza San Martín, con el
norte para arriba en y negativa. Va adentro de la app: el mapa del rider anda
sin señal y no gasta consultas. Hay que correrlo de nuevo solo si aparecen
calles nuevas.
"""
import json
import math
import re
import urllib.parse
import urllib.request
from pathlib import Path

LAT, LNG = -35.4756, -69.5847  # MyMapa.centroMalargue
KY, KX = 111132.0, 111320 * math.cos(math.radians(LAT))
CAJA = "-35.61,-69.75,-35.34,-69.42"
CONSULTA = f"""[out:json][timeout:50];(
way["highway"~"^(trunk|primary|secondary|tertiary|residential|unclassified|living_street|trunk_link|track)$"]({CAJA});
way["leisure"~"^(park|garden)$"]({CAJA});
way["waterway"~"^(river|canal|stream)$"]({CAJA}););out geom;"""
ANCHO = {"trunk": 3, "primary": 3, "secondary": 3, "tertiary": 2, "track": 0}


def metros(p):
    return round((p["lon"] - LNG) * KX), round((LAT - p["lat"]) * KY)


def simplificar(p, t):
    """Douglas-Peucker: saca los puntos que no cambian el dibujo."""
    if len(p) < 3:
        return p
    a, b = p[0], p[-1]
    largo = math.hypot(b[0] - a[0], b[1] - a[1])
    peor, k = 0, 0
    for i in range(1, len(p) - 1):
        d = (abs((b[0] - a[0]) * (a[1] - p[i][1]) - (a[0] - p[i][0]) * (b[1] - a[1])) / largo
             if largo else math.hypot(p[i][0] - a[0], p[i][1] - a[1]))
        if d > peor:
            peor, k = d, i
    return simplificar(p[: k + 1], t)[:-1] + simplificar(p[k:], t) if peor > t else [a, b]


def nombre(s):
    """"Avenida San Martín (Sur)" -> "Av. San Martín", como lo dice la gente."""
    s = re.sub(r"(?i) \((este|oeste|norte|sur|e|o|n|s)\)", "", s or "")
    return s.replace("Avenida", "Av.").replace("Comandante", "Cte.").replace("General ", "Gral. ")


pedido = urllib.request.Request(
    "https://overpass-api.de/api/interpreter",
    data=urllib.parse.urlencode({"data": CONSULTA}).encode(),
    headers={"User-Agent": "mapa-build/1.0"},
)
datos = json.load(urllib.request.urlopen(pedido, timeout=60))
calles, plazas, aguas = [], [], []
for e in datos["elements"]:
    g = [metros(p) for p in e["geometry"]]
    plano = lambda t: [v for q in simplificar(g, t) for v in q]  # noqa: E731
    if "highway" in e["tags"]:
        calles.append([ANCHO.get(e["tags"]["highway"], 1), nombre(e["tags"].get("name")), plano(2)])
    elif "leisure" in e["tags"]:
        plazas.append(plano(3))
    else:
        aguas.append(plano(6))
assert len(calles) > 500, "OpenStreetMap contestó de menos"
salida = Path(__file__).parent.parent / "apps/repartidor/assets/calles.json"
salida.write_text(
    json.dumps({"calles": calles, "plazas": plazas, "aguas": aguas}, ensure_ascii=False, separators=(",", ":")),
    encoding="utf-8",
)
print(salida, salida.stat().st_size // 1024, "KB", len(calles), "calles")
