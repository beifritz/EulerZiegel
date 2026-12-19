"""Vergleich im eigenen Prozess je Messung. Pfad zum gebauten Versuch übergeben."""
import os
import subprocess
import sys
from statistics import mean

reference = None
print("Modus Worker Ablage Takt_ms Dauer_s ersteZeile_ms Lieferungen maxWarten_ms RSS_MiB")
for mode in ("direct", "side-pairs"):
    for n in ("4", "10"):
        for db in ("frei", "db"):
            measurements = {0: [], 100: []}
            for ms in (0, 100, 100, 0):
                p = subprocess.run([sys.argv[1], n, mode, db], check=True, capture_output=True,
                                   text=True, env=dict(os.environ, TICK_MS=str(ms)), timeout=90)
                data, bricks = p.stdout.splitlines()
                if reference is None:
                    reference = bricks
                if not bricks or bricks != reference:
                    raise ValueError("Trefferliste weicht ab")
                seconds, first, deliveries, wait, memory = map(float, data.split()[3:])
                measurements[ms].append((seconds, first * 1000, deliveries, wait * 1000, memory))
            for ms, rows in measurements.items():
                print(mode, n, db, ms, *(round(mean(col), 3) for col in zip(*rows)), flush=True)
print("Identische Treffer:", len(reference.split(",")))
