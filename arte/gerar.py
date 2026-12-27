# SPDX-License-Identifier: GPL-3.0-only
"""Gera um atlas por idioma do Rydeme DRIVER (textos, icones, cartoes) e a tabela que o mod le.
As frases saem de frases.txt e as traducoes, de ../rydeme_idioma.luau.
Uso: node icones.mjs _tmp && python gerar.py _tmp ../rydecar <fonte dm-sans.woff2>"""
import sys, re, io
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
tmp, saida, fonte = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
S = 2                      # pixels por unidade de tela (tela = 1080 unidades de altura)
L = 2048
ESTILOS = {"titulo": (19, 700), "linha": (17, 450), "mini": (14, 500), "grande": (34, 700)}
def abrir(tam, peso):
    f = ImageFont.truetype(fonte, tam * S)
    eixos = f.get_variation_axes()
    f.set_variation_by_axes([peso if b"eight" in a["name"] else max(a["minimum"], min(a["maximum"], tam)) for a in eixos])
    return f
FONTES = {k: abrir(*v) for k, v in ESTILOS.items()}
GLIFOS = " !\"#$%&'()*+,-./0123456789:;?ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzÁÂÃÀÉÊÈËÍÎÓÔÕÚÇÑáâãàäéêèëíîïóôõöúùûçÜüñœ¿¡·'"
frases = {k: [] for k in ESTILOS}
est = None
for l in Path("frases.txt").read_text(encoding="utf8").splitlines():
    if l.startswith("["): est = l.strip("[]")
    elif l.strip(): frases[est].append(l)
TRADUCOES = dict(re.findall(r'(?m)^    \["(.+?)"\] = \{ (.+) \},$', Path("../rydeme_idioma.luau").read_text(encoding="utf8").split("local FRASES = {")[1].split("\n}\n")[0]))
def traduzir(frase, idioma):
    if idioma == "pt" or frase not in TRADUCOES: return frase
    return re.findall(r'"(.*?)"', TRADUCOES[frase])[("en", "es", "fr").index(idioma)]
def texto(t, f):
    a, d = f.getmetrics(); w = f.getlength(t)
    im = Image.new("L", (int(w) + 5, a + d), 0)
    ImageDraw.Draw(im).text((2, 0), t, font=f, fill=255)
    r = Image.new("RGBA", im.size, (255, 255, 255, 0)); r.putalpha(im)
    return r, w / S
# Formas: desenhadas 4x maiores e reduzidas, para a borda sair lisa.
def forma(w, h, fn):
    k = 4; im = Image.new("RGBA", (w * S * k, h * S * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im); fn(d, lambda *v: [x * S * k for x in v], S * k)
    pre = im.convert("RGBa").resize((w * S, h * S), Image.LANCZOS); return pre.convert("RGBA")
def rr(d, c, r, k, **o): d.rounded_rectangle(c, r * k, **{n: (int(v * k) if n == "width" else v) for n, v in o.items()})
FUNDO, CARTAO, TRACO, ROSA = (43, 43, 69, 255), (69, 69, 96, 255), (112, 112, 138, 255), (243, 111, 168, 255)
def compensar(im):
    """O vidro do celular clareia a imagem; as formas do app ja entram com a cor compensada."""
    lut = [round(255 * (c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4)) for c in (i / 255 for i in range(256))]
    return im.point(lut * 3 + list(range(256)))
def cartao(d, u, k):
    rr(d, u(0, 0, 295.5, 83.5), 7, k, fill=CARTAO); d.rectangle(u(0, 43, 295.5, 44), fill=TRACO)
def selecao(d, u, k): rr(d, u(0, 0, 303.5, 91.5), 10, k, outline=ROSA, width=3)
def compacto(d, u, k): rr(d, u(0, 0, 295.5, 59.5), 7, k, fill=CARTAO)
def selecao_c(d, u, k): rr(d, u(0, 0, 303.5, 67.5), 10, k, outline=ROSA, width=3)
def feito(d, u, k):
    """Circulo de corrida concluida, com o traco do check do Lucide."""
    d.ellipse(u(0, 0, 75.5, 75.5), fill=(118, 236, 206, 255))
    p = [(20 + x * 1.5, 20 + y * 1.5) for x, y in ((20, 6), (9, 17), (4, 12))]
    d.line(u(*[v for q in p for v in q]), fill=FUNDO, width=int(5 * k), joint="curve")
    for x, y in p: d.ellipse(u(x - 2.5, y - 2.5, x + 2.5, y + 2.5), fill=FUNDO)
def gerar(idioma):
    atlas = Image.new("RGBA", (L, L), (255, 255, 255, 0))
    itens = []
    for e, f in FONTES.items():
        for c in ("$0123456789?" if e == "grande" else GLIFOS): itens.append((("g", e, c), *texto(c, f)))
        for t in dict.fromkeys(traduzir(x, idioma) for x in frases[e]): itens.append((("f", e, t), *texto(t, f)))
    for p in sorted(tmp.glob("*.png")):
        im = Image.open(p).convert("RGBA")
        if p.stem == "marca": im = im.resize((96, 96), Image.LANCZOS)
        else:
            b = Image.new("RGBA", im.size, (255, 255, 255, 0)); b.putalpha(im.getchannel("A")); im = b
        itens.append((("i", "", p.stem), im, 0))
        if p.stem == "marca": itens.append((("i", "", "marca_vidro"), im, 0))
    for n, w, h, fn in [("cartao", 296, 84, cartao), ("selecao", 304, 92, selecao),
                        ("compacto", 296, 60, compacto), ("selecao_compacta", 304, 68, selecao_c), ("feito", 76, 76, feito)]:
        im = forma(w, h, fn)
        itens.append((("s", "", n), compensar(im) if n in ("cartao", "selecao", "compacto", "selecao_compacta", "feito") else im, 0))
    itens.append((("s", "", "branco"), Image.new("RGBA", (8, 8), (255,) * 4), 0))
    itens = [(c, compensar(im) if c[2] == "marca_vidro" else im, a) for c, im, a in itens]
    livres, tab = [(0, 0, L, L)], []
    def encaixar(w, h):
        """Menor sobra primeiro; corta o espaco usado em dois retangulos livres."""
        i = min((i for i, r in enumerate(livres) if r[2] >= w and r[3] >= h), default=None,
                key=lambda i: min(livres[i][2] - w, livres[i][3] - h))
        if i is None: sys.exit(f"atlas cheio: faltou {w}x{h}, livres {sorted(livres, key=lambda r: -r[2] * r[3])[:5]}")
        x, y, rw, rh = livres.pop(i)
        if rw - w < rh - h: novos = [(x + w, y, rw - w, h), (x, y + h, rw, rh - h)]
        else: novos = [(x + w, y, rw - w, rh), (x, y + h, w, rh - h)]
        livres.extend(r for r in novos if r[2] > 4 and r[3] > 4)
        return x, y
    for chave, im, av in sorted(itens, key=lambda i: (-i[1].height, -i[1].width)):
        x, y = (v + 2 for v in encaixar(im.width + 4, im.height + 4))
        atlas.paste(im, (x, y)); tab.append((chave, x, y, im.width, im.height, av))
    saida.mkdir(exist_ok=True)
    atlas.save(saida / f"atlas_{idioma}.png", optimize=True)
    q = lambda t: '"' + t.replace("\\", "\\\\").replace('"', '\\"') + '"'
    o = ["-- Gerado por arte/gerar.py: nao edite a mao.", "-- Cada peca: x, y, largura, altura no atlas (pixels) e avanco (unidades de tela).",
         f"return {{", f"    lado = {L},", f"    escala = {S},"]
    for t, nome in (("g", "glifos"), ("f", "frases")):
        o.append(f"    {nome} = {{")
        for e in ESTILOS:
            o.append(f"        {e} = {{")
            o += [f"            [{q(c[2])}] = {{ {x}, {y}, {w}, {h}, {av:.2f} }}," for c, x, y, w, h, av in tab if c[0] == t and c[1] == e]
            o.append("        },")
        o.append("    },")
    for t, nome in (("i", "icones"), ("s", "formas")):
        o.append(f"    {nome} = {{")
        o += [f"        [{q(c[2])}] = {{ {x}, {y}, {w}, {h} }}," for c, x, y, w, h, av in tab if c[0] == t]
        o.append("    },")
    o.append("}")
    Path(saida.parent / f"rydeme_atlas_{idioma}.luau").write_text("\n".join(o) + "\n", encoding="utf8", newline="\n")
    # Icone da tela inicial do celular
    ic = Image.open(tmp / "marca.png").convert("RGBA"); d = ImageDraw.Draw(ic)
    f = abrir(13, 800); w = f.getlength("DRIVER")
    big = Image.new("RGBA", (256, 256), (0, 0, 0, 0)); bd = ImageDraw.Draw(big)
    bd.rounded_rectangle((44, 188, 212, 236), 24, fill=ROSA); f = abrir(17, 800); w = f.getlength("DRIVER")
    bd.text((128 - w / 2, 212), "DRIVER", font=f, fill=(28, 28, 46, 255), anchor="lm")
    ic.alpha_composite(big); ic.save(saida / "icone.png")
    print("pecas", len(tab), "| livre %.0f%%" % (100 * sum(r[2] * r[3] for r in livres) / L / L))
for idioma in ("pt", "en", "es", "fr"): gerar(idioma)
