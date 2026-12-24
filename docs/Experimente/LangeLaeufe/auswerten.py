"""Validiert die Messmatrix und erzeugt die Vergleichstabelle in Markdown."""
import csv
from pathlib import Path
import sys

with Path(sys.argv[1]).open() as source:
    rows = list(csv.DictReader(source))
assert len(rows) == 98
baseline = [float(r["build"]) for r in rows if r["mode"] == "build"]
assert len(baseline) == 2
print("Build allein (s)", *baseline)
print("| Worker | Priorität | Build (s) | Ablauf | Kanten/s allein | Kanten/s mit Build | Kerne mit Build | Längste Lücke (ms) | Stop (ms) |")
print("|---:|---|---|---|---|---|---|---|---|")


def span(values, decimals=2):
    return "–".join(f"{x:.{decimals}f}" for x in (min(values), max(values)))


for n in ("10", "4"):
    for priority, raw in [("userInitiated", 25), ("utility", 17), ("background", 9)]:
        group = [r for r in rows if r["workers"] == n and r["priority"] == priority]
        for mode in ("scan", "check"):
            rates = []
            for load in (False, True):
                subset = [r for r in group if r["mode"] == mode and bool(float(r["build"])) == load]
                assert sorted((r["rep"], r["action"]) for r in subset) == [
                    ("1", "full"), ("1", "stop"), ("2", "full"), ("2", "stop")]
                for r in subset:
                    if r["action"] == "full":
                        assert f"worker={raw}/" in r["probes"] and f"executor={raw}/" in r["probes"]
                    if "earlyStop" in r["probes"]:
                        assert mode == "scan" and r["action"] == "stop" and not int(r["batches"])
                    assert abs(float(r["cpu"]) / float(r["seconds"]) - float(r["cores"])) < 1e-6
                    assert (float(r["stop"]) > 0) == (r["action"] == "stop")
                full = [r for r in subset if r["action"] == "full"]
                assert all(int(r["batches"]) >= 25 for r in full)
                rates.append(span([25000 / float(r["seconds"]) for r in full], 0))
            builds = span([float(r["build"]) for r in full])
            cores = span([float(r["cores"]) for r in full])
            gaps = span([1000 * float(r["maxGap"]) for r in full], 1)
            stops = span([1000 * float(r["stop"]) for r in subset if r["action"] == "stop"], 1)
            print("|", " | ".join([n, priority, builds, mode, *rates, cores, gaps, stops]), "|")
