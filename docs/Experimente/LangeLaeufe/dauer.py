"""Abwechselnd Scan und Prüfung bis zum Buildende, immer nur ein Prozess."""
import csv
from concurrent.futures import ThreadPoolExecutor
import subprocess
import time
from messen import root, cases, run

with (root / "dauer.csv").open("x") as output:
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow("rep workers priority build runs active cpu maxGap".split())
    for rep, order in [(1, [None] + cases), (2, cases[::-1] + [None])]:
        for case in order:
            n, priority = case or (0, "-")
            results = []
            with (root / "dauer.log").open("w") as log:
                start = time.monotonic()
                build = subprocess.Popen(["xcodebuild", "-scheme", "EulerZiegelCore",
                                          "-configuration", "Release", "-derivedDataPath",
                                          root / "load", "CODE_SIGNING_ALLOWED=NO", "clean", "build"],
                                         stdout=log, stderr=subprocess.STDOUT)
                # Auch beim letzten, über das Buildende hinauslaufenden Auftrag
                # die Endzeit des Builds unabhängig von der Suche erfassen.
                with ThreadPoolExecutor(max_workers=1) as pool:
                    def wait_for_build():
                        if build.wait() != 0:
                            raise RuntimeError("Build fehlgeschlagen")
                        return time.monotonic() - start

                    done = pool.submit(wait_for_build)
                    while case and not done.done():
                        mode = "scan" if (len(results) + rep) % 2 else "check"
                        results.append(run(n, priority, mode, "full"))
                    duration = done.result()
            writer.writerow([rep, n, priority, round(duration, 3), len(results),
                             round(sum(float(r[0]) for r in results), 3),
                             round(sum(float(r[1]) for r in results), 3),
                             round(max((float(r[4]) for r in results), default=0), 4)])
            output.flush()
            print(rep, n, priority, round(duration, 2), len(results), flush=True)
