"""Taktvergleich mit langen Paketen. Pfad zum gebauten Versuch übergeben.

Varianten: fest (0), Einzelkanten ohne Schnitt (3.600.000 ms), 1 s und 10 s.
Je Zustand Hin- und Rückreihenfolge in eigenen Prozessen.
"""
import os
import subprocess
import sys
from statistics import mean

TO, SIZE = os.environ.get("LANG_TO", "400000"), os.environ.get("LANG_SIZE", "50000")
ORDER = (0, 3_600_000, 1_000, 10_000)
reference = {}
print("Modus Worker Ablage Takt_ms Dauer_s ersteZeile_s Lieferungen Bereiche Laden_ms Prüfen_s", flush=True)
for mode in ("direct", "side-pairs"):
    for n in ("4", "10"):
        for db in ("frei", "db"):
            measurements = {ms: [] for ms in ORDER}
            for ms in ORDER + tuple(reversed(ORDER)):
                p = subprocess.run([sys.argv[1], "--lang", n, mode, db, TO, SIZE], check=True,
                                   capture_output=True, text=True, env=dict(os.environ, TICK_MS=str(ms)))
                data, bricks = p.stdout.splitlines()
                if not bricks or reference.setdefault(mode, bricks) != bricks:
                    raise ValueError("Trefferliste weicht ab")
                values = list(map(float, data.split()))
                measurements[ms].append(values)
                print("#", mode, n, db, ms, *values, flush=True)
            for ms, rows in measurements.items():
                print(mode, n, db, ms, *(round(mean(col), 3) for col in zip(*rows)), flush=True)
print("Identische Treffer:", {k: len(v.split(",")) for k, v in reference.items()})
