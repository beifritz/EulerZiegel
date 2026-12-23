#!/usr/bin/env python3
"""Zählt Suchraum und Prüfschritte der Suchwege bis zur größten Kante x.

Aufruf: python3 -I suchraum.py <x> [<x> …]

Gezählt wird nach den Schleifen des Core, ohne Parität, Residuen und Unterkante
(`lowerBound=off`, `minEdge` 1):

- C(x,3): kombinatorischer Suchraum aller Kantentripel a > b > c.
- P: pythagoreische Paare (a, b), b < a ≤ x, auch nicht primitive.
- Σb: Summe der kleineren Kante dieser Paare (Brute Force direct läuft je Paar über alle c < b).
- T: Tripelprüfungen, Summe über a von C(k_a, 2), k_a = Zahl der Partner von a.
- Brute Force direct: C(x,2) − 1 + Σb − P + T Quadratprüfungen (b-Schleife ab a = 3,
  c-Schleife je Paar über c < b, zweite Prüfung (b, c) je passendem (a, c)).
- Brute Force SidePairs: C(x,2) ohne Paare zweier ungerader Kanten (a² + b² ≡ 2 mod 4) plus T.
- Euklid/Gauß: P + T (Paare werden erzeugt statt gesucht).
"""
import sys
from math import comb, gcd


def count(x):
    partners = [0] * (x + 1)
    pairs = 0
    sum_b = 0
    m = 2
    # max(m² − n², 2mn) ≥ 2(√2 − 1)·m² ≈ 0,828·m²: größere m liefern keine Kathete ≤ x.
    while 0.82 * m * m <= x:
        for n in range(1, m):
            if (m - n) % 2 == 0 or gcd(m, n) != 1:
                continue
            u, v = m * m - n * n, 2 * m * n
            a0, b0 = max(u, v), min(u, v)
            if a0 > x:
                continue
            for s in range(1, x // a0 + 1):
                partners[s * a0] += 1
                pairs += 1
                sum_b += s * b0
        m += 1
    triplets = sum(k * (k - 1) // 2 for k in partners)
    return pairs, sum_b, triplets


def main():
    print("| x | C(x,3) | P | Σb | T | BF direct | BF SidePairs | Euklid/Gauß |")
    print("|---|---|---|---|---|---|---|---|")
    for x in map(int, sys.argv[1:]):
        pairs, sum_b, triplets = count(x)
        all_pairs = comb(x, 2)
        odd_pairs = comb((x + 1) // 2, 2)
        print(f"| {x:,} | {comb(x, 3):.3e} | {pairs:,} | {sum_b:,} | {triplets:,} | "
              f"{all_pairs - 1 + sum_b - pairs + triplets:,} | {all_pairs - odd_pairs + triplets:,} | {pairs + triplets:,} |")


if __name__ == "__main__":
    main()
