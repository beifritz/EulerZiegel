"""Vergleicht ausgeführte Swift-Regionen der Unit-Tests und echter CLI-Prozesse.

Nach der Testaktion des Schemas EulerZiegelCLI im Projektstamm aufrufen:
python3 docs/Experimente/CoverageZweige/coverage-zweige.py <DerivedData-Projekt>/Build
Optional als zweites Argument die Coverage.profdata der Testaktion angeben.
"""
import itertools
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile


def export(profile, binary, core):
    """Liest die gemeinsamen Quellpositionen unabhängig vom Namen des Targets."""
    raw = subprocess.check_output([
        "xcrun", "llvm-cov", "export", "-instr-profile=" + str(profile),
        binary, "-object", core,
    ])
    files = {}
    for item in json.loads(raw)["data"][0]["files"]:
        path = Path(item["filename"])
        if not path.is_relative_to(Path.cwd() / "Sources"):
            continue
        entries = {(line, col): count for line, col, count, mapped, start, gap
                   in item["segments"] if mapped and start and not gap}
        files[path.relative_to(Path.cwd())] = entries
    return files


def exercise(cli, folder):
    """Erfasst alle Optionskombinationen der sechs Suchwege und typische Fehler."""
    env = dict(os.environ, LLVM_PROFILE_FILE=str(folder / "cli-%m.profraw"))
    env["EULERZIEGEL_STORE"] = str(folder / "central.sqlite")

    calls = 0

    def run(*args, expected=0):
        nonlocal calls
        calls += 1
        result = subprocess.run([cli, *args], env=env, capture_output=True, text=True)
        if result.returncode != expected:
            raise RuntimeError((args, result.returncode, result.stderr[:300], result.stdout[:100]))

    for algo, axes in [
        ("euclid", [("generator", ["mn", "mn-step", "berggren"])]),
        ("gaussian", [("masks", ["all", "half"]), ("factors", ["trial", "sieve"])]),
        ("brute-force", [("parity", ["on", "off"]), ("residues", ["on", "off"])]),
    ]:
        for mode in ["direct", "side-pairs"]:
            for values in itertools.product(*(choices for _, choices in axes)):
                args = ["--algo", algo, "--mode", mode]
                for (key, _), value in zip(axes, values):
                    args.extend(["--option", f"{key}={value}"])
                run(*args, "--ranges", "1-1000", "--add-ons", "off")
                run(*args, "--ranges", "1-3000", "--range-size", "499", "--workers", "2")
                run(*args, "--ranges", "10-300,401-1000", "--min-edge", "10",
                    "--filter-stats", "on", "--side-pair-capacity", "4", "--all",
                    "--progress", "off", "--signposts", "on", "--cancellation", "off",
                    "--triplet-count", "off")
    for algo in ["euclid", "brute-force", "gaussian"]:
        for mode in ["direct", "side-pairs"]:
            for bounds in ["1", "1-2,4-5", "1-12"]:
                run("--algo", algo, "--mode", mode, "--ranges", bounds,
                    "--filter-stats", "on", "--range-size", "1")
    for generator in ["mn-step", "berggren"]:
        run("--algo", "euclid", "--option", "generator=" + generator, "--ranges", "1")
    for generator in ["mn", "mn-step", "berggren"]:
        run("--algo", "euclid", "--mode", "direct", "--ranges", "2900-3000",
            "--min-edge", "2900", "--option", "generator=" + generator)
    run("--algo", "euclid", "--option", "generator=berggren", "--ranges", "1-20000")
    run("--algo", "brute-force", "--mode", "direct", "--option", "parity=on",
        "--ranges", "2-12", "--min-edge", "2", "--filter-stats", "on")
    for minimum in ["5", "7", "11"]:
        run("--algo", "brute-force", "--mode", "direct", "--option", "parity=on",
            "--ranges", minimum + "-35", "--min-edge", minimum, "--filter-stats", "on")
    run("--algo", "gaussian", "--ranges", "1-70000", "--range-size", "70000")
    run("--profile", "Profiles/CLI-Debug/Coverage.json")
    profile = folder / "profile.json"
    minimal = {"name": "Test", "run": {"ranges": [{"start": 1, "end": 10}]},
               "search": {"algorithm": "gaussian", "mode": "direct"}}
    for addons in [None, {}, {"general": {}, "path": {}}]:
        profile.write_text(json.dumps(minimal if addons is None else dict(minimal, addOns=addons)))
        run("--profile", profile)
    profile.write_text(json.dumps(dict(minimal, search=dict(minimal["search"], options={"masks": "all"}))))
    run("--profile", profile)
    for invalid in ["{", "{}", "[]", dict(minimal, name=""), dict(minimal, unknown=1),
                    dict(minimal, run={"ranges": []}), dict(minimal, name=1)]:
        profile.write_text(invalid if isinstance(invalid, str) else json.dumps(invalid))
        run("--profile", profile, expected=2)
    run("--help")
    run("--capabilities")
    store = ["--store", str(folder / "test.sqlite")]
    run(*store, "--algo", "euclid", "--ranges", "1-500")
    run(*store, "--algo", "euclid", "--ranges", "1-1000")
    run(*store, "--algo", "euclid", "--ranges", "1-1000")
    run(*store, "--series")
    run(*store, "--check", "1", "--algo", "gaussian", "--ranges", "1-500")
    run(*store, "--check", "1", "--algo", "gaussian")
    run(*store, "--check", "1", "--algo", "gaussian", "--ranges", "1-500")
    run(*store, "--check", "unbekannt", expected=2)
    run(*store, "--check", "1", "--min-edge", "2", "--ranges", "2-1000", expected=2)
    run("--store", "--ranges", "300-350,500-550")
    run("--store", "--ranges", "1-400")
    run("--store", "--ranges", "1-600")
    for args in ["--store --store", "--check 1 --series", "--workers abc",
                 "--profile a --profile b", "--profile a --ranges 1-3",
                 "--option x", "--option masks=x", "--side-pair-capacity abc",
                 "--ranges 1-5 --min-edge 2", "--unknown x", "--ranges 10-1", "--ranges 1-3,2-4",
                 "--min-edge 0", "--workers 0", "--range-size 0", "--algo x",
                 "--mode x", "--option x=y", "--side-pair-capacity -1",
                 "--progress x", "--add-ons x", "--ranges x", "--workers"]:
        run(*args.split(), expected=2)
    print("CLI-Aufrufe", calls)


def main():
    build = Path(sys.argv[1]).resolve()
    products = build / "Products/Debug"
    core = products / "EulerZiegelCore.framework/EulerZiegelCore"
    tests = products / "EulerZiegelCoreTests.xctest/Contents/MacOS/EulerZiegelCoreTests"
    cli = products / "eulerziegel"
    if len(sys.argv) > 2:
        profile = Path(sys.argv[2])
    else:
        profile, = (build / "ProfileData").glob("*/Coverage.profdata")
    unit = export(profile, tests, core)
    if not any("/Core/" in str(path) and any(entries.values()) for path, entries in unit.items()):
        raise RuntimeError("Fehlende Core-Coverage der Unit-Tests")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        exercise(cli, folder)
        merged = folder / "cli.profdata"
        profiles = list(folder.glob("*.profraw"))
        if not profiles:
            raise RuntimeError("CLI ohne Coverage-Instrumentierung")
        subprocess.run(["xcrun", "llvm-profdata", "merge", "-sparse", *profiles,
                        "-o", merged], check=True)
        live = export(merged, cli, core)

    if not any("/Core/" in str(path) and any(entries.values()) for path, entries in live.items()):
        raise RuntimeError("Fehlende Core-Coverage der CLI")
    totals = [0, 0, 0]
    print("Datei gemeinsame_Positionen Testtreffer nur_Tests Zeile:Spalte")
    for path in sorted(unit):
        if path not in live:
            print(path, "ohne CLI-Gegenstück")
            continue
        shared = unit[path].keys() & live[path].keys()
        hits = {key for key in shared if unit[path][key]}
        only = sorted(key for key in hits if not live[path][key])
        totals = [n + len(keys) for n, keys in zip(totals, (shared, hits, only))]
        print(path, len(shared), len(hits), len(only), *(f"{line}:{col}" for line, col in only))
    print("Summe", *totals)


if __name__ == "__main__":
    main()
