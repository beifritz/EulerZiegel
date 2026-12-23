#!/usr/bin/env python3
"""Rechnet die gezählten Schritte aus suchraum.py über 10⁸ hinaus hoch, mit Fehlerklammer.

Aufruf: python3 -I hochrechnung.py

Die Stützstellen sind Ausgaben von suchraum.py (1–10⁸). Je Größe v(x) wird aus den
beiden größten Stützstellen weitergerechnet:

- Obergrenze: konstante Steigung in x, v ∝ x^s. Die gemessene Steigung fällt mit x.
- Untergrenze: v/x ∝ (ln x)^q mit konstantem q. Der gemessene Exponent q steigt mit x.

Beide Trends sind über alle Stützstellen monoton; der wahre Wert liegt daher zwischen den
Grenzen. Mittelwert ist das geometrische Mittel. Rückwärtsprobe: dieselbe Klammer aus
kleineren Stützstellen muss die gezählten Werte bei 10⁷ und 10⁸ enthalten.

Laufzeit mit 10 Workern, ideal skaliert, Raten aus README (Messung 23.12.2026):
Euklid SidePairs 8,6–10·10⁷ Schritte/s, Gauß direct t = α·x + β·G.
"""
from math import log

XS = [1e4, 3e4, 1e5, 3e5, 1e6, 3e6, 1e7, 3e7, 1e8]
P = [14474, 49309, 185864, 616426, 2269788, 7397939, 26809924, 86316349, 309224756]
T = [45883, 203162, 994413, 4109573, 18978874, 75151393, 333396507, 1279847155, 5512440813]
G = [25666, 102070, 456786, 1771112, 7727917, 29323236, 125186214, 466728920, 1956889721]
PT = [p + t for p, t in zip(P, T)]

WORKERS = 10
EUCLID_RATE = (8.6e7, 1.0e8)          # Schritte/s je Worker
ALPHA, BETA = 1.963e-7, 2.067e-8      # Gauß direct: s je Kante, s je Schritt


def bounds(v, n, x):
    """Klammer für v(x) aus den Stützstellen n−1 und n."""
    x0, x1, v0, v1 = XS[n - 1], XS[n], v[n - 1], v[n]
    s = log(v1 / v0) / log(x1 / x0)
    q = log((v1 / x1) / (v0 / x0)) / log(log(x1) / log(x0))
    return x * (v1 / x1) * (log(x) / log(x1)) ** q, v1 * (x / x1) ** s


def duration(seconds):
    for unit, size in [("Tage", 86400), ("h", 3600), ("min", 60)]:
        if seconds >= 2 * size:
            return f"{seconds / size:.1f} {unit}"
    return f"{seconds:.0f} s"


def main():
    print("Rückwärtsprobe (Klammer aus zwei Stützstellen, Abweichung des Mittels):")
    for name, v in [("P+T", PT), ("G", G)]:
        for n, target in [(4, 6), (4, 8), (6, 8)]:
            lo, hi = bounds(v, n, XS[target])
            inside = lo <= v[target] <= hi
            mid = (lo * hi) ** 0.5
            print(f"  {name} aus {XS[n]:.0e} → {XS[target]:.0e}: "
                  f"{'in' if inside else 'NICHT in'} Klammer, Mittel {mid / v[target] - 1:+.1%}")
    print()
    print("| x | P+T (Euklid SidePairs) | Euklid SidePairs | G (Gauß direct) | Gauß direct |")
    print("|---|---|---|---|---|")
    n = len(XS) - 1
    for x in [1e9, 1e10, 1e11, 1e12]:
        plo, phi = bounds(PT, n, x)
        glo, ghi = bounds(G, n, x)
        e_lo, e_hi = plo / EUCLID_RATE[1] / WORKERS, phi / EUCLID_RATE[0] / WORKERS
        g_lo, g_hi = [(ALPHA * x + BETA * g) / WORKERS for g in (glo, ghi)]
        print(f"| {x:.0e} | {plo:.2e}–{phi:.2e} | {duration(e_lo)} – {duration(e_hi)} | "
              f"{glo:.2e}–{ghi:.2e} | {duration(g_lo)} – {duration(g_hi)} |")


if __name__ == "__main__":
    main()
