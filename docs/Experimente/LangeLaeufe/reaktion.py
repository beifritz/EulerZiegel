"""Antwortzeiten ohne Build. Apple Events lesen nur die Zahl der Xcode-Fenster."""
import csv
import subprocess
import tempfile
from pathlib import Path
from statistics import median
from messen import root, cases, end

script = """
const xcode = Application("Xcode")
xcode.windows.length
const values = []
const start = Date.now()
while (Date.now() - start < 5000) {
    const before = Date.now()
    const count = xcode.windows.length
    values.push(Date.now() - before)
    delay(0.05)
}
values.join(" ")
"""


def summary(values):
    values.sort()
    return [len(values), round(median(values), 3),
            round(values[int(0.95 * (len(values) - 1))], 3), round(values[-1], 3)]


with (root / "reaktion.csv").open("x") as output:
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow("workers priority target count medianMS p95MS maxMS".split())
    for case in [None] + cases:
        n, priority = case or (0, "-")
        probe = subprocess.Popen(["osascript", "-l", "JavaScript", "-e", script],
                                 stdout=subprocess.PIPE, text=True)
        samples = []
        iteration = 0
        while case and probe.poll() is None:
            with tempfile.TemporaryDirectory(dir=root) as folder:
                path = Path(folder)
                (path / "ref.sqlite").write_bytes((root / "reference").read_bytes())
                mode = "scan" if iteration % 2 == 0 else "check"
                result = subprocess.check_output([root / "versuch", priority, str(n), mode,
                                                  str(end), "pulse", path], text=True)
                samples.extend(1000 * float(x) for x in result.split())
                iteration += 1
        result, _ = probe.communicate(timeout=30)
        if probe.returncode:
            raise RuntimeError("Xcode-Abfrage fehlgeschlagen")
        writer.writerow([n, priority, "Xcode"] + summary(list(map(float, result.split()))))
        if case:
            writer.writerow([n, priority, "MainActor"] + summary(samples))
        output.flush()
