"""Aufruf mit drei Release-CLIs in der Reihenfolge Referenz, Basis, Parität."""
import itertools
import re
import statistics
import subprocess
import sys

reference, basic, parity = sys.argv[1:]
variants = (reference, basic, parity)
modes = ("direct", "side-pairs")


def run(binary, mode, ranges, minimum=1, algorithm="brute-force", options=(), stats=False):
    args = [binary, "--algo", algorithm, "--mode", mode, "--ranges", ranges,
            "--min-edge", str(minimum), "--workers", "1", "--range-size", "20000",
            "--add-ons", "on", "--progress", "on", "--triplet-count", "on",
            "--filter-stats", "on" if stats else "off", "--all", "-v"]
    for option in options:
        args.extend(["--option", option])
    result = subprocess.run(args, capture_output=True, text=True)
    if result.returncode or "Ergebnis vollständig" not in result.stdout:
        raise RuntimeError((args, result.stderr[-500:], result.stdout[-500:]))
    output = result.stdout
    # Ziegelliste „  1. a × b × c“; Tripel stehen nur mit -v.
    bricks = sorted(re.findall(r"^\s*[\d.]+\. ([\d.]+ × [\d.]+ × [\d.]+)$", output, re.M))
    count = re.search(r"^Ziegel: ([\d.]+)$", output, re.M)
    if not count or len(bricks) != int(count[1].replace(".", "")):
        raise ValueError(output)
    triples = re.findall(r"^Tripel: (.+)$", output, re.M)
    seconds = float(re.search(r"Dauer: ([\d.,]+)s", output)[1].replace(",", "."))
    candidates = re.search(r"Filter: Kandidaten ([\d.,]+)", output)[1] if stats else None
    return (bricks, triples), seconds, candidates


def check():
    for ranges, minimum in [("1-3", 1), ("240-240", 44), ("240-240", 45),
                            ("201-300,801-1000", 6), ("1-2000", 1)]:
        expected = run(reference, "direct", ranges, minimum)[0][0]
        for algorithm, mode in itertools.product(("brute-force", "euclid", "gaussian"), modes):
            configs = [()]
            if algorithm == "brute-force":
                configs = list(itertools.product(("parity=on", "parity=off"),
                                                 ("residues=on", "residues=off")))
            for options in configs:
                args = mode, ranges, minimum, algorithm, options
                results = [run(binary, *args)[0] for binary in variants]
                if any(value != results[0] for value in results) or results[0][0] != expected:
                    raise ValueError((args, results, expected))
        print("OK", ranges, minimum, len(expected))


def measure(mode, ranges):
    expected = run(reference, mode, ranges)[0]
    for binary in variants:
        value, _, candidates = run(binary, mode, ranges, stats=True)
        if value != expected or run(binary, mode, ranges)[0] != expected:
            raise ValueError(binary)
        print(mode, binary, candidates, len(value[0]), value[1])
    samples = {binary: [] for binary in variants}
    for order in list(itertools.permutations(variants)) * 2:
        for binary in order:
            value, seconds, _ = run(binary, mode, ranges)
            if value != expected:
                raise ValueError(binary)
            samples[binary].append(round(seconds * 1000))
    for binary, times in samples.items():
        print(binary, statistics.median(times), times)


if __name__ == "__main__":
    check()
    measure("direct", "1-15000")
    measure("side-pairs", "1-20000")
