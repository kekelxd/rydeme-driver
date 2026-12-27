# SPDX-License-Identifier: GPL-3.0-only
"""Gera ../rydeme_lugares.luau com as lojas, os bancos e os esconderijos reais do mapa.

Uso: python lugares.py <world_poi_catalog.hpp do VISE>
Coordenadas: catalogo do vise-menu, vindo de shyncf-source/gta6-runtime-hashes.
"""
import collections
import pathlib
import re
import sys

LINHA = re.compile(r'\{"([^"]+)", "poi_cat_(\w+)", 0x\w+u, (-?[\d.]+)f, (-?[\d.]+)f, (-?[\d.]+)f\}')
BANCO = re.compile(r"Fleeca|Lombank|ShoreFront|Druthers|Gibson|Sinfrontera")
LOJA = re.compile(r"^247 - |LTD Food|Convenience Store|Liquor|Mini Mart|Grocer|Bodega|Creek Country Store|Dollar Domain")

ESCONDERIJO = re.compile(r"Trap House|Stash House|Hideout|Warehouse|Storage|Motel|Garage|Junkyard|Auto Scrap|Abandoned|Trailer Park|RV Park|Fishing Shacks|Meth Lab|Boatworks|Towing|Safehouse")
NAO_ESCONDE = re.compile(r"Gang Hideout|Biker|Sky Garage|Pawn|Charger|Recover|Parking")

todos = [(n, c, float(x), float(y), float(z)) for n, c, x, y, z in LINHA.findall(pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"))]
vezes = collections.Counter(n for n, *_ in todos)

lugares = []
for grupo in (1, 2):  # postos por ultimo: so entram onde nao ha uma loja do lado
    for n, c, x, y, z in sorted(todos, key=lambda t: vezes[t[0]]):
        if c == "banks":
            tipo = "banco" if BANCO.search(n) else "loja"
        elif c == "pawn_jewelry" or (c in ("bars_food", "retail") and LOJA.search(n)):
            tipo = "loja"
        elif c == "gas_ev" and "Charger" not in n:
            tipo = "posto"
        else:
            continue
        if (tipo == "posto") != (grupo == 2):
            continue
        if any((x - b[2]) ** 2 + (y - b[3]) ** 2 < (40 if tipo == "posto" else 5) ** 2 for b in lugares):
            continue
        lugares.append((n, "banco" if tipo == "banco" else "loja", x, y, z))

# Esconderijos: lugares fechados ou afastados onde faz sentido uma dupla sumir depois do assalto.
esconderijos = []
for n, c, x, y, z in todos:
    if c not in ("venues_crime", "properties", "places") or not ESCONDERIJO.search(n) or NAO_ESCONDE.search(n) or z > 90:
        continue
    if any((x - b[2]) ** 2 + (y - b[3]) ** 2 < 60 ** 2 for b in esconderijos):
        continue
    esconderijos.append((n, "esconderijo", x, y, z))
lugares += esconderijos

# Estabelecimentos onde um passageiro comum desce. Barraca, maquina e balcao interno ficam de fora.
GRUPOS = (
    ("aeroporto", re.compile(r"^VCIA .*Terminal$|H J Edwards Airport")),
    ("lazer", re.compile(r"Stadium|Arena$|Theat(er|re)$|Casino|Mall$|Zoo$|Raceway Park$|Malibu Club|Mini Golf|Adventure Golf$|Bowling|Country Club$|Shore Club")),
    ("hotel", re.compile(r"Hotels?$|Hotel & Spa|^Hotel \w+$|Inn$|Motel")),
    ("beleza", re.compile(r"Salon|Barber|Hair|Cutz|Clip & Fade|Tattoo|Ink\b|Ink Co")),
    ("treino", re.compile(r"Gym|Fitness|Muscle|Zenith")),
)
DENTRO = re.compile(r"Stall|Stand\b|Kiosk|Speaker|Rooftop|Poolside|Pool Bar|Lobby|Indoor|Outdoor|Balcony|Champagne Bar|VIP|Counter|Home Bar|Tent|Penthouse|Condominiums|Apts|Desk|Help |Mission|Yard Sale|Guest|^Pool\b|Gym Deli")
NAO_VAI = re.compile(r"Gun|Ammu|Firearm|Pawn|Gas\b|Hunting|Shot\b|Tire|Produce|Farms|Truck Stop|Trap|Cabaret|Quickscope|Impound|Abandoned|\ufffd")
LETRAS = re.compile(r"^[A-Za-z0-9 .,'&/!+\-áâãàéêíóôõúçñü]+$")
passeios = []
for n, c, x, y, z in todos:
    n = n.strip()
    if DENTRO.search(n) or NAO_VAI.search(n) or not LETRAS.match(n) or len(n) > 34:
        continue
    tipo = next((g for g, r in GRUPOS if r.search(n)), None)
    if tipo in ("aeroporto", "lazer", "hotel"):
        if c not in ("places", "retail", "venues_crime", "properties"):
            continue
    elif c == "gyms":
        tipo = "treino"
    elif c == "tattoo":
        tipo = "beleza"
    elif tipo == "beleza" and c in ("clothing", "retail"):
        pass
    elif c == "bars_food":
        tipo = "compras" if LOJA.search(n) else "comer"
    elif c in ("clothing", "retail"):
        tipo = "comer" if re.search(r"Grill|Tavern|Wolf|Anchor|Lounge|Bar$", n) else "compras"
    else:
        continue
    if any(n == b[0] and (x - b[2]) ** 2 + (y - b[3]) ** 2 < 80 ** 2 for b in passeios):
        continue
    passeios.append((n, tipo, x, y, z))
lugares += passeios

lugares.sort(key=lambda t: (t[1], t[0], t[2]))
saida = ["-- Gerado por arte/lugares.py: { nome, tipo, x, y, z }. Nao edite a mao.", "return {"]
saida += ['    { "%s", "%s", %.1f, %.1f, %.1f },' % t for t in lugares]
saida.append("}")
destino = pathlib.Path(__file__).resolve().parent.parent / "rydeme_lugares.luau"
destino.write_text("\n".join(saida) + "\n", encoding="utf-8", newline="\n")
print(collections.Counter(t[1] for t in lugares))
