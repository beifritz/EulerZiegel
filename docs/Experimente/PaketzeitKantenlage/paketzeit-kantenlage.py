"""Brute-Force-Paketzeiten aus einer kurzen, unabhängigen Probe vorhersagen."""
import argparse
import math
import os
import sqlite3
import subprocess
import tempfile
from pathlib import Path

STARTS = (1_000_001, 2_000_001, 4_000_001, 6_000_001)


def measure(cli, mode, starts, widths, size):
    intervals = list(zip(starts, widths, strict=True))
    selection = ",".join(f"{a}-{a + width - 1}" for a, width in intervals)
    with tempfile.TemporaryDirectory() as tmp:
        db = Path(tmp) / "probe.sqlite"
        result = subprocess.run(
            [cli, "--algo", "brute-force", "--mode", mode, "--workers", str(len(starts)),
             "--ranges", selection, "--range-size", str(size), "--progress", "on",
             "--store", str(db)], text=True, capture_output=True,
            env={k: v for k, v in os.environ.items() if k != "EULERZIEGEL_STORE"})
        if result.returncode:
            raise RuntimeError(result.stderr)
        con = sqlite3.connect(db)
        try:
            rows = con.execute("SELECT start_edge, end_edge, seconds FROM ranges ORDER BY rowid").fetchall()
        finally:
            con.close()
        expected = [(a + i, a + min(width, i + size) - 1)
                    for a, width in intervals for i in range(0, width, size)]
        if sorted((a, b) for a, b, _ in rows) != expected or any(t <= 0 for _, _, t in rows):
            raise ValueError("Unvollständige Messreihe")
        return rows


def cost(a, b, position):
    return (b - a + 1) * ((a + b) / 2 if position else 1)


def predict(rows, width, decay=1, position=False):
    seconds = units = 0
    for a, b, t in rows:
        seconds = seconds * decay + t
        units = units * decay + cost(a, b, position)
    return [seconds / units * cost(a, a + width - 1, position) for a in STARTS]


def target_test(cli, mode, workers, repeat):
    # Kurze Probe mit vier Paketen pro Startpunkt, danach genau ein Paket je Startpunkt.
    starts = STARTS if workers == 4 else tuple(1_000_001 + i * 550_000 for i in range(10))
    sample = measure(cli, mode, starts, [128] * workers, 32)
    units = sum(cost(a, b, True) for a, b, _ in sample)
    budget = 10 * units / sum(t for _, _, t in sample)
    # Summe der a-Werte = n * (a + (n - 1) / 2). Positive Lösung ohne Auslöschung.
    widths = [max(1, round(2 * budget / (math.sqrt((a - 0.5)**2 + 2 * budget) + a - 0.5)))
              for a in starts]
    print(mode, workers, "Worker, Ziel 10 s, Größen", widths)
    for _ in range(repeat):
        rows = measure(cli, mode, starts, widths, max(widths))
        actual = [t for _, _, t in sorted(rows)]
        error = sum(abs(t - 10) for t in actual) / (10 * workers)
        print("Ist", [round(v, 3) for v in actual], "mittlere Zielabweichung %", round(100 * error, 2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cli")
    parser.add_argument("--repeat", type=int, default=0, help="Unabhängige lange Läufe je Suchweg")
    parser.add_argument("--target-workers", type=int, choices=(4, 10),
                        help="Statt fester Breite die Länge je Paket für zehn Sekunden vorhersagen")
    args = parser.parse_args()
    if args.repeat < 0:
        parser.error("--repeat muss mindestens null sein")
    for mode in ("direct", "side-pairs"):
        if args.target_workers:
            target_test(args.cli, mode, args.target_workers, args.repeat)
            continue
        sample = measure(args.cli, mode, STARTS, [512] * len(STARTS), 128)
        estimate = predict(sample, 1, position=True)[-1]
        width = max(1, round(60 / estimate))
        print(mode, "Paketgröße", width, "Probe", round(sum(t for _, _, t in sample), 3))
        forecasts = [predict(sample, width), predict(sample, width, 15 / 16),
                     predict(sample, width, position=True)]
        for label, values in zip(("Mittel", "15/16", "Lage"), forecasts):
            print(label, [round(v, 3) for v in values])
        for _ in range(args.repeat):
            actual = [t for _, _, t in sorted(measure(args.cli, mode, STARTS, [width] * len(STARTS), width))]
            errors = [sum(abs(x - y) for x, y in zip(actual, forecast)) / sum(actual)
                      for forecast in forecasts]
            print("Ist", [round(v, 3) for v in actual], "Fehler %", [round(100 * e, 2) for e in errors])


if __name__ == "__main__":
    main()
