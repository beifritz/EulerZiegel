# Auswertung: Experiment `experiment/gauss-direct`

Stand 2026-12-12. Fragestellung [VI]: Kann Gauß ohne Seitenpaartabelle arbeiten?

## Idee

`GaussianSidePairSearch.forEachPartner` liefert zu einer größten Kante `a` alle
Partner `b < a` mit `a² + b² = □` auf einmal. Die Seitenpaartabelle mit einer
Zeile je Kante braucht Gauß deshalb nicht: Es genügt, die Partner einer Kante in
einem wiederverwendeten Puffer zu sammeln und paarweise auf eine ganzzahlige
dritte Flächendiagonale zu prüfen. Euklid und Brute Force brauchen die Tabelle
weiter, weil bei ihnen die Paare einer Kante verstreut eintreffen.

## Umsetzung

- `Sources/Core/Search/GaussianDirectSearch.swift`, Suchweg `gaussian/direct`.
  Er nutzt `GaussianFactorSieve`, `forEachPartner`, `PartnerWorkspace` und die
  Siebblöcke aus der Seitenpaarsuche mit.
- Prüfreihenfolge wie im `SidePairCollector`: Jeder neue Partner wird gegen alle
  früheren geprüft. Dadurch entstehen dieselben Ziegel.
- Hooks: `step` je Kante, `checkpoint` in der Paarschleife; Tripelzahl
  `+= Partnerzahl`.
- Fähigkeiten: allgemeine Add-ons und `tripletCount`. `sidePairCapacity` ist
  wirkungslos, weil es keine Tabelle gibt; Filter sind nicht zulässig.

## Messung

Release-CLI, Median aus 3 abwechselnden Läufen.

| Lauf | gaussian/side-pairs | gaussian/direct |
| --- | --- | --- |
| 1…10 Mio., 1 Worker, Add-ons aus | 8,83 s | 7,79 s (−12 %) |
| 1…10 Mio., 1 Worker, Add-ons an | 8,82 s | 7,77 s |
| 1…10 Mio., Speicherspitze | 98 MB | 41 MB |
| 100 Mio., 100 Worker, Add-ons an (ohne Fortschritt) | 16,57 s | 14,04 s (−15 %) |
| 100 Mio., Speicherspitze | 842 MB | 318 MB (−62 %) |
| Performance-Test 1…600.000 (XCTest, 10 Iterationen) | 0,369 s | 0,316 s (−14 %) |

- Ziegellisten (sortiert, Hash) identisch: 180.953 Ziegel bis 10 Mio.,
  1.815.841 bis 100 Mio.; Tripelzahl 26.809.924 bzw. 309.224.756.
- Speicherspitze: `/usr/bin/time -l`, maximum resident set size.
- Die Ersparnis kommt aus dem Wegfall der Tabelle: je Bereich eine Million leere
  Zeilen-Arrays samt Reservierung und deren Freigabe.

## Bewertung

`gaussian/direct` ist bei gleichem Ergebnis schneller und braucht deutlich
weniger Speicher als `gaussian/side-pairs`. Ob der Seitenpaar-Modus für Gauß
erhalten bleibt (Vergleich, gemeinsames Gerüst `SidePairTable.scan`) oder `direct`
der Standard für Gauß wird, entscheidet [VI] (offen in `docs/ProjectNotes.md`).
