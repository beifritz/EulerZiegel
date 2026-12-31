# Prüft den Prototyp: Paarvergleich bei X = 10.000 und Zählwerte N(X) gegen Daten/dev.sqlite.
# Vorher `sh teiler.sh --check` ausführen; das baut build/teiler.
from pathlib import Path
import sqlite3, subprocess
root = Path(__file__).resolve().parent
teiler = root / 'build' / 'teiler'
LIMIT = 100000000
db = sqlite3.connect((root.parents[2] / 'Daten/dev.sqlite').as_uri() + '?mode=ro', uri=True)
A = [a for a, in db.execute('select a from bricks where a <= ? order by a', (LIMIT,))]
subprocess.run([teiler, '--check'], check=True)
X = sorted(set(range(1001)) | {q for a in A if a <= 100000 for q in (a - 1, a)}
           | {10000, 100000, 1000000, 10000000, 20000000, 30000000, 50000000, LIMIT})
raw = subprocess.check_output([teiler, *map(str, X)], text=True).splitlines()
assert len(raw) == len(X)
for x, line in zip(X, raw):
    n, count = map(int, line.split()[:2])
    assert n == x and count == sum(a <= x for a in A), (x, line)
print(len(X), 'Grenzen bestätigt:', raw[-1])
