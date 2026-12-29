"""Vergleicht Release-Läufe ohne Datenbank, Aufruf mit dem Pfad zur CLI."""
import re
import statistics
import subprocess
import sys


def measure(cli, algorithm, mode, selection, arguments):
    command = [cli, "--algo", algorithm, "--mode", mode, "--ranges", selection,
               "--add-ons", "on", "--progress", "on", "--all", "-v", *arguments.split()]
    output = subprocess.run(command, check=True, capture_output=True, text=True).stdout
    if "Ergebnis vollständig" not in output or "Rechner: release" not in output:
        raise ValueError("Vollständiger Release-Lauf erforderlich")
    # Ziegelliste „  1. a × b × c“ und Zeile „Ziegel: N“ der Textausgabe (-v für den Rechner).
    bricks = re.findall(r"^\s*[\d.]+\. ([\d.]+ × [\d.]+ × [\d.]+)$", output, re.M)
    if not bricks or len(bricks) != int(re.search(r"^Ziegel: ([\d.]+)$", output, re.M)[1].replace(".", "")):
        raise ValueError("Unvollständige Ziegelliste")
    seconds = re.search(r"Dauer: ([0-9.,]+)\s*s", output)[1]
    return round(float(seconds.replace(",", ".")) * 1000), bricks


def compare(cli, algorithm, mode, selection, size):
    variants = ["--tune", f"--workers 10 --range-size {size}",
                f"--workers 5 --range-size {size}", f"--workers 10 --range-size {size * 4}"]
    times = [[] for _ in variants]
    for iteration in range(6):
        for offset in range(len(variants)):
            index = (iteration + offset) % len(variants)
            elapsed, bricks = measure(cli, algorithm, mode, selection, variants[index])
            if selection in references and bricks != references[selection]:
                raise ValueError(f"Abweichung bei {algorithm}/{mode} {selection}")
            references[selection] = bricks
            if iteration:
                times[index].append(elapsed)
    print(algorithm, mode, selection, len(bricks), [statistics.median(t) for t in times], times, flush=True)


if __name__ == "__main__":
    references = {}
    for mode in ["direct", "side-pairs"]:
        for bounds in ["1-20000", "20001-40000"]:
            compare(sys.argv[1], "brute-force", mode, bounds, 500)
    for algorithm, mode in [("euclid", "side-pairs"), ("gaussian", "direct")]:
        compare(sys.argv[1], algorithm, mode, "1-2000000", 12500)
