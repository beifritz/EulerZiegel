"""Prüft die drei Flächen jedes primitiven Ziegels einer SQLite-Ablage."""
import argparse
import sqlite3
from collections import Counter, defaultdict
from contextlib import closing
from itertools import combinations
from math import gcd, isqrt
from pathlib import Path


def analyse(bricks):
    pairs = Counter()
    bases = defaultdict(set)
    factors = Counter()
    distribution = Counter()
    special = []
    for brick in bricks:
        a, b, c = brick
        if not (a > b > c > 0 and gcd(a, b, c) == 1):
            raise ValueError(f"Ungültiger primitiver Ziegel {brick}")
        scales = []
        for x, y in combinations(brick, 2):
            k = gcd(x, y)
            u, v = x // k, y // k
            square = u*u + v*v
            if gcd(u, v) != 1 or isqrt(square)**2 != square or (k*u, k*v) != (x, y):
                raise ValueError(f"Ungültige Fläche {(x, y)} in {brick}")
            scales.append(k)
            pairs[x, y] += 1
            bases[u, v].add(brick)
            factors[k] += 1
        if any(gcd(i, j) != 1 for i, j in combinations(scales, 2)):
            raise ValueError(f"Gemeinsamer Teiler der Faktoren {scales} in {brick}")
        distribution[scales.count(1)] += 1
        if scales.count(1) == 2:
            if max(scales) % 120:
                raise ValueError(f"Teilbarkeit durch 120 verletzt: {brick}, {scales}")
            special.append((*brick, *scales))

    total = sum(pairs.values())
    print("Ziegel, Flächen, primitiv, skaliert:", len(bricks), total,
          factors[1], total - factors[1])
    print("Primitive Flächen pro Ziegel:", sorted(distribution.items()))
    print("Verschiedene Paare und Grundformen:", len(pairs), len(bases))
    print("Paare nach Häufigkeit:", sorted(Counter(pairs.values()).items()))
    print("Grundformen in mehreren Ziegeln:", sum(len(b) > 1 for b in bases.values()))
    print("Häufigste Grundformen:", Counter({p: len(b) for p, b in bases.items()}).most_common(5))
    print("Häufigste Faktoren:", factors.most_common(5))
    print("Faktoren der einzigen skalierten Fläche:", Counter(max(r[3:]) for r in special))
    if special:
        print("ggT der Faktoren dieser Flächen:", gcd(*(max(r[3:]) for r in special)))
    print("a b c k_ab k_ac k_bc")
    for row in special:
        print(*row)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path)
    args = parser.parse_args()
    with closing(sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True)) as db:
        analyse(db.execute("SELECT a, b, c FROM bricks ORDER BY a, b, c").fetchall())
