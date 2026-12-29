#!/usr/bin/env python3
# A/B-Laufzeitvergleich zweier Release-CLIs (z. B. getaggter Stand gegen develop).
# Läufe abwechselnd (Reihenfolge je Runde gedreht), Median je Seite, ein Worker.
# Kein Bestandteil eines Xcode-Targets.
#
# Builds, z. B. alter Stand per Worktree:
#   git worktree add /tmp/ez-alt v0.5.0
#   xcodebuild -project /tmp/ez-alt/EulerZiegel.xcodeproj -scheme "EulerZiegelCLI (Release)" \
#       -derivedDataPath /tmp/ez-alt-build build
#   xcodebuild -project EulerZiegel.xcodeproj -scheme "EulerZiegelCLI (Release)" \
#       -derivedDataPath /tmp/ez-neu-build build
#
# Lauf: je Argument ein Suchweg mit Optionen, z. B.
#   python3 docs/Experimente/EuclidAddOnVergleich/ab-messung.py \
#       --alt /tmp/ez-alt-build/Build/Products/Release/eulerziegel \
#       --neu /tmp/ez-neu-build/Build/Products/Release/eulerziegel \
#       "--algo euclid --mode side-pairs" "--algo euclid --mode side-pairs --progress --triplet-count"
#
# Instruktionen und Zyklen eines Einzellaufs: /usr/bin/time -l <cli> <argumente>

import argparse
import statistics
import subprocess

parser = argparse.ArgumentParser()
parser.add_argument("--alt", required=True, help="Pfad der alten CLI")
parser.add_argument("--neu", required=True, help="Pfad der neuen CLI")
parser.add_argument("--range", default="1-10000000", help="Bereich größter Kanten")
parser.add_argument("--runs", type=int, default=5, help="Läufe je Seite")
parser.add_argument("specs", nargs="+", help="CLI-Argumente je Messung")
args = parser.parse_args()
bins = {"alt": args.alt, "neu": args.neu}


def run(binary, cli_args):
    """Dauer in Sekunden aus der TSV-Endzeile (`--tsv`, Spalte `dauer_s`)."""
    out = subprocess.check_output([binary, *cli_args, "--tsv"], stderr=subprocess.DEVNULL, text=True)
    header, row = (line.split("\t") for line in out.strip().splitlines()[-2:])
    return float(row[header.index("dauer_s")])


for spec in args.specs:
    cli_args = spec.split() + ["--ranges", args.range, "--workers", "1"]
    times = {k: [] for k in bins}
    for i in range(args.runs):
        order = list(bins) if i % 2 == 0 else list(bins)[::-1]
        for k in order:
            times[k].append(run(bins[k], cli_args))
    m = {k: statistics.median(v) for k, v in times.items()}
    print(f"{spec:55s} alt {m['alt']:.3f}s neu {m['neu']:.3f}s ({100 * (m['neu'] / m['alt'] - 1):+.1f} %)", flush=True)
