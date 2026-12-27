# SPDX-License-Identifier: GPL-3.0-only
"""Gera rydeme_carros.luau (nome, marca e categoria de cada modelo).
Uso: python carros.py <VISE/docs/re-deep/scarlett-1.0.2.1-assets.md> ../rydeme_carros.luau"""
import re, sys
from pathlib import Path
PADRAO = {"compacts": "economico", "sedans": "economico", "muscle": "economico", "pickups_trucks": "economico",
          "off_road": "economico", "vans": "economico", "sports_classics": "economico",
          "coupes": "conforto", "suvs": "conforto", "sports": "conforto", "super": "luxo", "motorcycles": "moto"}
TROCA = {
    "conforto": "asterope2 meritlx stanierg2 buffalo buffalo6 dominator7 dominator9 minivan guardiantx2 montagnepu",
    "luxo": "windsor2 astron baller2 baller8 cavalcade3 dubsta jubilee reblagts schutzen toros xls schafter3 schafters "
            "raiden jugular tailgater2 paragon vstr cypher drafter neon comet7 carbonizzare growler animus",
    "economico": "elegy futo grouse penumbra penumbraff fr36 wymankitcar mesa patriot3",
    # Sem lugar para passageiro, ou feitos para outra coisa.
    "recusado": "bandito bfinjection4 blast blazer4 dominatorbuggy dzy200 dzy80 marshall outlaw verus swamp wastelander "
                "boxville journey taco hustler",
}
TROCA = {m: c for c, l in TROCA.items() for m in l.split()}
MARCAS = """Vapid Karin Pfister Gallivanter Albany Bravado Benefactor Declasse Buckingham Dundreary Canis Mammoth Übermacht Pegassi
BF Maibatsu Nagasaki Schyster Imponte Classique Annis Dinka HVY Willard Obey Grotti Invetero Fathom Ocelot Ascot Coil Emperor
Reynolds Progen Piccia Taci Truffade Granforma Sirius Brute Osprey Mer-Can Principe LCC Western""".split()
grupo, linhas, usados = None, [], set()
for l in Path(sys.argv[1]).read_text(encoding="utf8").splitlines():
    if l.startswith("#"):
        m = re.match(r"#### `(\w+)` \(\d+\)", l); grupo = m[1] if m else None
    m = re.match(r"\| `(\w+)` \| (.+?) \| `(0x[0-9A-F]{16})` \|", l)
    if not m or grupo not in PADRAO: continue
    nome = re.sub(r"^'\d\d ", "", m[2]); marca, _, resto = nome.partition(" ")
    if marca not in MARCAS or not resto: marca, resto = "", nome
    usados.add(m[1])
    linhas.append((m[3], resto, marca, TROCA.get(m[1], PADRAO[grupo])))
assert not set(TROCA) - usados, set(TROCA) - usados
o = ["-- Gerado por arte/carros.py: nao edite a mao.", "-- modelo = { nome, marca, categoria }", "return {"]
o += [f'    ["{h}"] = {{ "{n}", "{m}", "{c}" }},' for h, n, m, c in sorted(linhas, key=lambda x: (x[2], x[1]))] + ["}"]
Path(sys.argv[2]).write_text("\n".join(o) + "\n", encoding="utf8", newline="\n")
print(len(linhas), "modelos;", "sem marca:", [n for _, n, m, _ in linhas if not m])
