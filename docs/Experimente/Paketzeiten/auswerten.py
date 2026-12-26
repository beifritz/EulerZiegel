#!/usr/bin/env python3
"""Ziegel/s und Kanten/s je Suchweg über der größten Kante a aus `package_times`.

Aufruf: python3 -I auswerten.py <Datenbank> [Klassen je Dekade, Standard 2] [erste Klasse bis, Standard 10.000]

Die Rechenzeit eines Pakets ist Workerzeit (`EulerCore.Batch.elapsed`), nicht Wandzeit;
die Raten gelten daher je Worker. Ein Paket wird linear über seine Kanten auf die
Klassen verteilt, damit gesammelte Fundzeitpunkte (SidePairs) nicht stören. Klassen, die
ein Paket nur anteilig enthalten, sind entsprechend unscharf; deshalb bilden alle Kanten bis zur
ersten Paketgrenze (Standard 10.000) eine gemeinsame erste Klasse.
"""
import math
import sqlite3
import sys
from collections import defaultdict


def main() -> None:
    path = sys.argv[1]
    per_decade = int(sys.argv[2]) if len(sys.argv) > 2 else 2
    first = int(sys.argv[3]) if len(sys.argv) > 3 else 10_000
    db = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    rows = db.execute(
        "SELECT r.path, p.start_edge, p.end_edge, p.seconds, p.bricks"
        " FROM package_times p JOIN runs r ON r.id = p.run_id"
    ).fetchall()

    # Klasse k umfasst die Kanten (10^((k-1)/n), 10^(k/n)], z. B. bei n = 1 die Klasse 6
    # die Kanten 100.001 bis 1.000.000; so liegen Auswahlgrenzen wie 10^6 am Klassenende.
    def upper_of(klass: int) -> int:
        return math.floor(10 ** (klass / per_decade) + 1e-9)

    def bin_of(edge: int) -> int:
        klass = math.ceil(math.log10(max(edge, first)) * per_decade - 1e-12)
        while upper_of(klass) < edge:
            klass += 1
        return klass

    # Je Suchweg und Klasse: Kanten, Sekunden, Ziegel.
    totals = defaultdict(lambda: [0.0, 0.0, 0.0])
    for search_path, start, end, seconds, bricks in rows:
        edges = end - start + 1
        lower = start
        while lower <= end:
            klass = bin_of(lower)
            upper = min(end, max(upper_of(klass), first))
            share = (upper - lower + 1) / edges
            entry = totals[(search_path, klass)]
            entry[0] += upper - lower + 1
            entry[1] += seconds * share
            entry[2] += bricks * share
            lower = upper + 1

    paths = sorted({p for p, _ in totals})
    classes = sorted({k for _, k in totals})
    print("| a bis | " + " | ".join(paths) + " |")
    print("|---|" + "---|" * len(paths))
    for klass in classes:
        cells = []
        for search_path in paths:
            edges, seconds, bricks = totals.get((search_path, klass), (0, 0, 0))
            if edges == 0 or seconds <= 0:
                cells.append("–")
            else:
                cells.append(f"{edges / seconds:.3g} K/s · {bricks / seconds:.3g} Z/s")
        print(f"| {upper_of(klass):,} | ".replace(",", ".") + " | ".join(cells) + " |")


if __name__ == "__main__":
    main()
