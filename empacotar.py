# SPDX-License-Identifier: GPL-3.0-only
"""Monta dist/rydeme-driver-<versao>.zip no formato da pasta do port. Uso: python empacotar.py 1.0.0"""
import sys, zipfile
from pathlib import Path
aqui = Path(__file__).parent
(aqui / "dist").mkdir(exist_ok=True)
destino = aqui / "dist" / f"rydeme-driver-{sys.argv[1]}.zip"
itens = [(aqui / "rydecar.luau", "scripts/rydecar.luau")]
itens += [(f, f"scripts/lib/{f.name}") for f in sorted(aqui.glob("rydeme_*.luau"))]
itens += [(f, f"scripts/rydecar/{f.name}") for f in sorted((aqui / "rydecar").glob("*.png"))]
itens += [(aqui / n, f"rydeme-driver/{n}") for n in ("LICENSE", "TERCEIROS.txt")]
# No pacote, os guias se chamam LEIA-ME.md (portugues) e README.md (ingles).
pt = (aqui / "README.md").read_text(encoding="utf8").replace("README.en.md", "README.md")
en = (aqui / "README.en.md").read_text(encoding="utf8").replace("README.md", "LEIA-ME.md")
# O icone do topo so existe no repositorio.
pt, en = (t[t.index("# Rydeme DRIVER"):] for t in (pt, en))
with zipfile.ZipFile(destino, "w", zipfile.ZIP_DEFLATED) as z:
    for origem, nome in itens:
        z.write(origem, nome)
    z.writestr("rydeme-driver/LEIA-ME.md", pt)
    z.writestr("rydeme-driver/README.md", en)
print(destino.name, len(itens) + 2, "arquivos")
