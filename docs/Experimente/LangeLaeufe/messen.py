"""Im Projektverzeichnis mit dem Arbeitsverzeichnis als Argument starten."""
import csv
from pathlib import Path
import subprocess
import sys
import tempfile
import time

root = Path(sys.argv[1]).resolve()
end = 25000
cases = [(n, p) for n in (10, 4) for p in ("userInitiated", "utility", "background")]


def run(n, priority, mode, action):
    with tempfile.TemporaryDirectory(dir=root) as folder:
        path = Path(folder)
        if mode != "seed":
            (path / "ref.sqlite").write_bytes((root / "reference").read_bytes())
        result = subprocess.check_output([root / "versuch", priority, str(n), mode,
                                          str(end), action, path], text=True)
        if mode == "seed":
            (root / "reference").write_bytes((path / "ref.sqlite").read_bytes())
            return []
        fields = result.strip().split(maxsplit=6)
        assert len(fields) == 7 and (action == "stop" or int(fields[3]) > 0) and (action == "stop" or "worker=" in fields[6])
        return fields


def measure(rep, case, load):
    rows = []
    with (root / "build.log").open("w") as log:
        start = time.monotonic()
        if load:
            build = subprocess.Popen(["xcodebuild", "-scheme", "EulerZiegelCore",
                                      "-configuration", "Release", "-derivedDataPath",
                                      root / "load", "CODE_SIGNING_ALLOWED=NO", "clean", "build"],
                                     stdout=log, stderr=subprocess.STDOUT)
        if case:
            n, priority = case
            modes = ["scan", "check"] if rep == 1 else ["check", "scan"]
            if load:
                while "SwiftCompile normal" not in (root / "build.log").read_text():
                    if build.poll() is not None:
                        raise RuntimeError("SwiftCompile fehlt")
                    time.sleep(0.05)
            for action in ("stop", "full"):
                for mode in modes:
                    offset = time.monotonic() - start
                    data = run(n, priority, mode, action)
                    rows.append([n, priority, mode, action, round(offset, 3)] + data)
        if load:
            if rows and build.poll() is not None:
                raise RuntimeError("Build vor Messende beendet")
            if build.wait() != 0:
                raise RuntimeError("Build fehlgeschlagen")
            duration = time.monotonic() - start
            if rows:
                assert duration > rows[-1][4] + float(rows[-1][5])
        for row in rows or [[0, "-", "build", "-"] + [""] * 8]:
            writer.writerow([rep, round(duration, 3) if load else 0] + row)
        output.flush()
        print(rep, case, load, round(time.monotonic() - start, 1), flush=True)


if __name__ == "__main__":
    with (root / "daten.csv").open("x") as output:
        writer = csv.writer(output, lineterminator="\n")
        writer.writerow("rep build workers priority mode action offset seconds cpu cores batches maxGap stop probes".split())
        run(10, "userInitiated", "seed", "full")
        for rep in (1, 2):
            order = cases if rep == 1 else cases[::-1]
            for load in (True, False) if rep == 1 else (False, True):
                if load and rep == 2:
                    measure(rep, None, True)
                for case in order:
                    measure(rep, case, load)
                if load and rep == 1:
                    measure(rep, None, True)
