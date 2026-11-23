"""Genera las figuras de resultados del reporte SmartPark.

Lee resultados/ondas.vcd y resultados/lat.log (producidos por run_all.sh)
y escribe formas_onda.png y latencia.png en resultados/. Requiere matplotlib.
Uso (desde la carpeta simulacion/):  python3 analisis/generar_figuras.py
"""
import collections
import random
import re
import statistics as st
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

SIM = Path(__file__).resolve().parent.parent / "resultados"
OUT = SIM
INK, MUTED, B, O = "#0b0b0b", "#9a9993", "#2a78d6", "#eb6834"
plt.rcParams.update({"font.family": "serif", "font.size": 9, "axes.edgecolor": "#52514e",
                     "xtick.color": "#52514e", "ytick.color": "#52514e"})


def leer_vcd(ruta):
    ids, vals, t = {}, collections.defaultdict(list), 0
    for line in open(ruta):
        line = line.strip()
        m = re.match(r"\$var \w+ (\d+) (\S+) (\S+)", line)
        if m:
            ids[m.group(2)] = m.group(3)
            continue
        if line.startswith("#"):
            t = int(line[1:])
            continue
        if line.startswith("b"):
            v, i = line[1:].split()
            if i in ids:
                vals[ids[i]].append((t, int(v.replace("x", "0").replace("z", "0"), 2)))
        elif len(line) >= 2 and line[0] in "01xz" and line[1:] in ids:
            vals[ids[line[1:]]].append((t, int(line[0]) if line[0] in "01" else 0))
    return vals, t / 1e6


def figura_ondas():
    vals, tend = leer_vcd(SIM / "ondas.vcd")

    def serie(nombre, bit=None):
        return [(tt / 1e6, (v >> bit) & 1 if bit is not None else v) for tt, v in vals[nombre]]

    filas = [("TRIG[0]", "TRIG", 0, B), ("ECHO[0]", "ECHO", 0, B), ("TRIG[1]", "TRIG", 1, B),
             ("ECHO[1]", "ECHO", 1, B), ("candidato_valido[0]", "candidato_valido", 0, INK),
             ("ocupado[0]", "ocupado", 0, INK), ("valido[1]", "valido", 1, INK)]
    buses = [("canal en turno", "canal", lambda v: "cajón %d" % (v + 1)),
             ("destino (HEX0)", "destino", lambda v: {0: "—", 1: "1", 2: "2"}[v])]
    n = len(filas) + len(buses)
    fig, ax = plt.subplots(figsize=(7.2, 4.3))
    yt, yl = [], []
    for y, (lab, nom, bit, c) in enumerate(filas):
        base = (n - 1 - y) * 1.4
        xs, ys = [], []
        for tt, v in serie(nom, bit):
            if xs:
                xs.append(tt)
                ys.append(ys[-1])
            xs.append(tt)
            ys.append(v)
        xs.append(tend)
        ys.append(ys[-1])
        ax.plot(xs, [base + 0.9 * v for v in ys], color=c, lw=1.2)
        yt.append(base + 0.45)
        yl.append(lab)
    for j, (lab, nom, fmt) in enumerate(buses):
        base = (n - 1 - len(filas) - j) * 1.4
        s = serie(nom) + [(tend, None)]
        for k in range(len(s) - 1):
            a, v = s[k]
            b = s[k + 1][0]
            if b <= a:
                continue
            ax.plot([a, b], [base, base], color=O, lw=1)
            ax.plot([a, b], [base + 0.9, base + 0.9], color=O, lw=1)
            ax.plot([a, a], [base, base + 0.9], color=O, lw=0.8)
            if b - a > 1.2:
                ax.text((a + b) / 2, base + 0.45, fmt(v), ha="center", va="center", fontsize=7.5)
        yt.append(base + 0.45)
        yl.append(lab)
    ax.set_yticks(yt)
    ax.set_yticklabels(yl, fontsize=8)
    ax.set_xlabel("tiempo de simulación (ms); reloj escalado y PAUSA = 1.5 ms solo para legibilidad")
    for tt, txt in [(9.005, "cajón 1 pasa a 8 cm"), (22.005, "se desconecta ECHO 2")]:
        ax.axvline(tt, color=MUTED, lw=0.8, ls="--")
        ax.text(tt + 0.2, n * 1.4 - 0.15, txt, fontsize=7.5, color="#52514e", va="top")
    ax.set_xlim(0, tend)
    ax.set_ylim(-0.3, n * 1.4)
    for sp in ["top", "right", "left"]:
        ax.spines[sp].set_visible(False)
    ax.tick_params(axis="y", length=0)
    fig.tight_layout()
    fig.savefig(OUT / "formas_onda.png", dpi=170)


def figura_latencia():
    d = collections.defaultdict(list)
    for l in open(SIM / "lat.log"):
        p = l.strip().split(",")
        if p[0] == "LAT":
            d[p[1]].append(float(p[3]))
    orden = [("LIBRE_A_OCUPADO", "libre → ocupado"), ("OCUPADO_A_LIBRE", "ocupado → libre"),
             ("DESCONEXION", "desconexión → excluido")]
    fig, ax = plt.subplots(figsize=(6.6, 2.8))
    random.seed(3)
    for i, (k, _) in enumerate(orden):
        v = d[k]
        yy = len(orden) - 1 - i
        ax.boxplot(v, positions=[yy], orientation="horizontal", widths=0.45, showfliers=False,
                   medianprops=dict(color=INK, lw=1.6), boxprops=dict(color="#52514e"),
                   whiskerprops=dict(color="#52514e"), capprops=dict(color="#52514e"))
        ax.scatter(v, [yy + random.uniform(-0.15, 0.15) for _ in v], s=12, color=B, alpha=0.8,
                   zorder=3, edgecolors="white", linewidths=0.4)
        ax.text(max(v) + 6, yy, f"mediana {st.median(v):.0f} ms (n={len(v)})", va="center", fontsize=8)
        print(k, len(v), "min %.1f med %.1f media %.1f max %.1f" % (min(v), st.median(v), st.mean(v), max(v)))
    tch = 133.3
    for x, txt, ha in [(30, "timeout\n30 ms", "center"), (tch, "$T_{ch}$", "right"),
                       (tch + 30, "$T_{ch}$+30", "left"), (2 * tch, "$2T_{ch}$", "center")]:
        ax.axvline(x, color=MUTED, lw=0.8, ls="--")
        dx = -2 if ha == "right" else 2 if ha == "left" else 0
        ax.text(x + dx, len(orden) - 0.42, txt, ha=ha, va="bottom", fontsize=7.5, color="#52514e")
    ax.set_yticks(range(len(orden)))
    ax.set_yticklabels([l for _, l in orden][::-1])
    ax.set_xlabel("latencia simulada (ms)")
    ax.set_xlim(0, 360)
    ax.set_ylim(-0.6, len(orden) + 0.05)
    ax.grid(axis="x", color="#e6e5e0", lw=0.6)
    ax.set_axisbelow(True)
    for sp in ["top", "right"]:
        ax.spines[sp].set_visible(False)
    fig.tight_layout()
    fig.savefig(OUT / "latencia.png", dpi=170)


if __name__ == "__main__":
    figura_ondas()
    figura_latencia()
    print("Figuras escritas en", OUT)
