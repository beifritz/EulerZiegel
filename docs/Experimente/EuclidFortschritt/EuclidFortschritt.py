"""Aufruf: python3 docs/Experimente/EuclidFortschritt/EuclidFortschritt.py CLI Messordner Kennung"""
import hashlib
import pathlib
import re
import subprocess
import sys

cli, folder, label = sys.argv[1:]
root = pathlib.Path(folder)
root.mkdir(exist_ok=True, parents=True)
profile = "Profiles/CLI-Release/100mil-Release.json"
version = subprocess.check_output([cli, "--version"], text=True).strip()
print(version, flush=True)


def run(name, upper, options, enabled):
    args = [cli, *options.split(), "--progress", enabled, "--all", "-v"]
    output = subprocess.run(args, text=True, capture_output=True, check=True)
    text = output.stdout
    if "Rechner: release" not in text or "Ergebnis vollständig" not in text:
        raise ValueError("Vollständiger Release-Lauf erforderlich")
    # Ziegelliste „  1. a × b × c“; Rechner und Tripel stehen nur mit -v.
    bricks = re.findall(r"^\s*[\d.]+\. ([\d.]+ × [\d.]+ × [\d.]+)$", text, re.M)
    count = int(re.sub(r"\D", "", re.search(r"^Ziegel: (.+)$", text, re.M)[1]))
    triplets = re.search(r"Tripel: (.+)", text)[1]
    result = "\n".join([triplets, *bricks])
    reference = root / f"{upper}.txt"
    if not reference.exists():
        reference.write_text(result)
    if len(bricks) != count or not count or reference.read_text() != result:
        raise ValueError(f"Abweichung bei {args}")
    duration = re.search(r"Dauer: (.+)", text)[1]
    with (root / f"{label}.log").open("a") as log:
        print(version, args, text, output.stderr, file=log)
    print(name, enabled, duration, count, triplets, hashlib.sha256(result.encode()).hexdigest()[:12], flush=True)


for order in [("off", "on"), ("on", "off")]:
    for enabled in order:
        run("100M", 100000000, f"--profile {profile} --tune", enabled)
for workers in [1, 2, 5, 10]:
    for enabled in ["off", "on"]:
        run(f"10M-{workers}", 10000000,
            f"--ranges 1-10000000 --algo euclid --mode side-pairs --workers {workers} "
            "--range-size 100000 --side-pair-capacity 4", enabled)
if label == "nachher":
    for algorithm, upper in [("gaussian", 100000000), ("euclid", 10000000)]:
        for enabled in ["on", "off"]:
            run(algorithm + "-direct", upper, f"--ranges 1-{upper} --algo {algorithm} --mode direct --tune", enabled)
