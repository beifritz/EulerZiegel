"""Wiederholt den auffälligen Stop-Fall und bewahrt Fehlerausgaben auf."""
import subprocess
from messen import run

failures = 0
for attempt in range(1, 51):
    try:
        row = run(4, "background", "scan", "stop")
        print(attempt, row[3], row[5], row[6])
    except subprocess.CalledProcessError as error:
        print(attempt, error.returncode, error.output.strip())
        failures += 1
print("Fehler", failures)
