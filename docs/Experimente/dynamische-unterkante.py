"""Prüft dynamische Untergrenzen für Partner der größten Kante."""
import argparse
import sqlite3
from contextlib import closing
from itertools import combinations
from math import gcd, isqrt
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
    observed = set()
    print("Ziegel und größte Kante:", len(rows), max((r[0] for r in rows), default=0))
    for a, b, c in rows:
        for role, x in (("b", b), ("c", c)):
            d = isqrt(a*a + x*x)
            g = gap(a, x)
            if d*d != a*a + x*x or x < lower(a, g) or x % 4 == 2:
                raise ValueError((a, b, c, x))
            if d - a <= 14:
                observed.add((d - a, role, (a, b, c)))
            groups.setdefault((role, gap(a, x)), []).append((d - a, a, b, c))
    for g, items in sorted(groups.items()):
        print("(Partner, Schranke), Anzahl, Minimum (Abstand, a, b, c):", g, len(items), min(items))
    return observed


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


def square_divisors(x):
    """Alle Teiler von x² aus den verdoppelten Exponenten von x."""
    divisors = [1]
    prime = 2
    while prime * prime <= x:
        exponent = 0
        while x % prime == 0:
            x //= prime
            exponent += 2
        if exponent:
            divisors = [d * prime**e for e in range(exponent + 1) for d in divisors]
        prime = 3 if prime == 2 else prime + 2
    if x > 1:
        divisors = [d * f for f in (1, x, x*x) for d in divisors]
    return divisors


def search(limit, g):
    """Liefert alle primitiven Ziegel je Rolle des Partners mit Abstand g."""
    hits = {"b": set(), "c": set()}
    tested = 0
    for x in range(1, isqrt(g * (2*limit + g)) + 1):
        a, remainder = divmod(x*x - g*g, 2*g)
        if remainder or a <= x or a % 4 == 2 or x % 4 == 2:
            continue
        if a % 2 and x % 2:
            continue
        tested += 1
        for u in square_divisors(x):
            if u >= x:
                continue
            v = x*x // u
            if (v-u) % 2:
                continue
            y = (v-u) // 2
            if y >= a or y == x or gcd(a, x, y) != 1:
                continue
            square = a*a + y*y
            if isqrt(square)**2 == square:
                hits["b" if x > y else "c"].add((a, max(x, y), min(x, y)))
    return tested, hits


def reference(limit):
    """Unabhängige vollständige Partnersuche für kleine Grenzen ohne Paritätsfilter."""
    results = {}
    for a in range(3, limit + 1):
        partners = [x for x in range(1, a) if isqrt(a*a + x*x)**2 == a*a + x*x]
        for c, b in combinations(partners, 2):
            if gcd(a, b, c) == 1 and isqrt(b*b + c*c)**2 == b*b + c*c:
                for role, x in (("b", b), ("c", c)):
                    g = isqrt(a*a + x*x) - a
                    results.setdefault((g, role), set()).add((a, b, c))
    return results


def check_search(limit=1000):
    expected = reference(limit)
    for g in range(1, isqrt(2*limit*limit) - limit + 1):
        _, hits = search(limit, g)
        for role, bricks in hits.items():
            if bricks != expected.get((g, role), set()):
                raise ValueError((g, role, bricks))
    for g, brick in [(3, (6336, 748, 195)), (14, (693, 480, 140)), (4, (240, 117, 44))]:
        if brick not in search(brick[0], g)[1]["c"]:
            raise ValueError((g, brick))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path)
    parser.add_argument("--abstaende", action="store_true", help="Abstände 1 bis 14 vollständig prüfen")
    args = parser.parse_args()
    check_bounds()
    with closing(sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True)) as db:
        observed = verify(db.execute("SELECT a,b,c FROM bricks").fetchall())
    for limit in (1000, 10000, 100000, 1000000):
        candidates(limit)

    if args.abstaende:
        check_search()
        found = set()
        for g in range(1, 15):
            tested, hits = search(3_037_000_499, g)
            print("Abstand", g, "Paare", tested, flush=True)
            for role, bricks in hits.items():
                found.update((g, role, brick) for brick in bricks)
                print(role, len(bricks), sorted(bricks), flush=True)
        print("Nur in der Suche:", sorted(found - observed))
        print("Nur im Bestand:", sorted(observed - found))
