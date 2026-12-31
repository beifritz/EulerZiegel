# Externe Laufzeit Teiler gegen Gauß direkt (ein Worker) mit Ausgabe aller Ziegel.
# Aufruf: python3 -B vergleich.py [X]; vorher `sh teiler.sh --check`.
from pathlib import Path
import re, sqlite3, statistics, subprocess, sys, time
root = Path(__file__).resolve().parent
X = int(sys.argv[1]) if len(sys.argv) > 1 else 100000000
db = sqlite3.connect((root.parents[2] / 'Daten/dev.sqlite').as_uri() + '?mode=ro', uri=True)
ref = db.execute('select a, b, c from bricks where a <= ? order by a, b, c', (X,)).fetchall()
def cmd(name, x):
    if name == 'Teiler':
        return [root / 'build' / 'teiler', '--all', str(x)]
    return ['eulerziegel', '--algo', 'gaussian', '--mode', 'direct', '--ranges', f'1-{x}',
            '--workers', '1', '--range-size', '10000', '--all', '--add-ons', 'off']
def run(name, x):
    start = time.perf_counter()
    out = subprocess.run(cmd(name, x), capture_output=True, check=True).stdout.decode()
    sec = time.perf_counter() - start
    if name == 'Teiler':
        found = [tuple(map(int, row.split())) for row in out.splitlines()[1:]]
    else:
        found = sorted(tuple(int(t.replace('.', '')) for t in m)
                       for m in re.findall(r'([\d.]+) × ([\d.]+) × ([\d.]+)', out))
    return sec, found
names = ['Teiler', 'Gauss']
for n in names:
    run(n, 100000)
print(subprocess.check_output(['eulerziegel', '--version'], text=True).strip())
print('X\tRunde\tVerfahren\tZiegel\tSekunden')
times = {n: [] for n in names}
for i in range(3):
    for n in names if i % 2 == 0 else names[::-1]:
        sec, found = run(n, X)
        assert found == ref, (n, len(found), len(ref))
        times[n].append(sec)
        print(f'{X}\t{i + 1}\t{n}\t{len(found)}\t{sec:.6f}', flush=True)
t, g = (statistics.median(times[n]) for n in names)
print(f'Median Teiler {t:.3f} s, Gauß {g:.3f} s, Faktor {g / t:.2f}')
