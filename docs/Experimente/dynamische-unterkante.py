"""Prüft dynamische Untergrenzen für Partner der größten Kante."""
import argparse
import sqlite3
from contextlib import closing
from math import isqrt
from pathlib import Path


def lower(a, gap):
    """Kleinste ganze Kathete bei vorgegebenem Mindestabstand der Diagonale."""
    return isqrt(gap * (2 * a + gap) - 1) + 1


def gap(a, x):
    """Für primitive Ziegel sind alle geraden Kanten Vielfache von vier."""
    if a % 2:
        return 2
    return 1 if x % 2 else 4


def verify(rows):
    groups = {}
    for a, b, c in rows:
        for x in (b, c):
            d = isqrt(a*a + x*x)
            g = gap(a, x)
            if d*d != a*a + x*x or x < lower(a, g) or x % 4 == 2:
                raise ValueError((a, b, c, x))
        groups.setdefault(gap(a, c), []).append((isqrt(a*a + c*c) - a, a, b, c))
    for g, items in sorted(groups.items()):
        print("Schranke, Anzahl, Minimum (Abstand, a, b, c):", g, len(items), min(items))


def candidates(limit, minimum=1):
    """Zählt Partner vor dem Paritätsfilter wie bei Brute Force SidePairs."""
    total = basic = improved = 0
    for a in range(minimum + 1, limit + 1):
        if a % 4 == 2:
            continue
        total += a - minimum
        basic += min(a, max(minimum, lower(a, 1))) - minimum
        # Eine gemeinsame Schleifengrenze für beide Partnerparitäten.
        improved += min(a, max(minimum, lower(a, gap(a, 1)))) - minimum
    print("Obergrenze, Kandidaten, entfallen (Basis, mit Parität):",
          limit, total, basic, improved, f"{improved/total:.3%}")


def check_bounds():
    for a in range(2, 2001):
        for x in range(1, a):
            square = a*a + x*x
            if isqrt(square)**2 != square:
                continue
            if x < lower(a, 1):
                raise ValueError((a, x))
            if a % 4 != 2 and x % 4 != 2 and x < lower(a, gap(a, x)):
                raise ValueError((a, x))
    for a in (1, 240, 6336, 3_037_000_499):
        for g in (1, 2, 4):
            x = lower(a, g)
            if not (x-1)**2 < g*(2*a+g) <= x*x:
                raise ValueError((a, g))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path)
    args = parser.parse_args()
    check_bounds()
    with closing(sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True)) as db:
        verify(db.execute("SELECT a,b,c FROM bricks"))
    for limit in (1000, 10000, 100000, 1000000):
        candidates(limit)
