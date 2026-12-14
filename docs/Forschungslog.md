# Forschungslog

Datierte Kurzeinträge zu Experimenten, Messungen und mathematischen Beobachtungen,
neueste oben. Ausführliche Auswertungen und Skripte liegen unter `docs/Experimente/`;
Codeänderungen und Entscheidungen stehen im [Changelog](../CHANGELOG.md), offene
Aufgaben in den [ProjectNotes](ProjectNotes.md).

Beobachtungen gelten für die genannten Grenzen und Builds; sie sind keine Beweise.
Ältere Messwerte sind nicht automatisch Messwerte des aktuellen Core.

## 2026-12-14 – Paritätszählung der direkten Brute Force (Release)

- Bis 2.000 mit `residues=on`: mit `parity=on` 3.346.862 Kandidaten, davon 865.967
  Paritätsablehnungen (26 %); ohne Parität 3.347.642 Kandidaten. Ziegel unverändert (23).
- Release-CLI bis 40.000, 1 Worker, Median aus 9 Läufen alt/neu abwechselnd: Add-ons aus
  1,144 / 1,128 s; Standard ohne Statistik 1,737 / 1,736 s; mit Statistik 4,084 / 4,075 s;
  `parity=off` 1,250 / 1,250 s.
- Perf-Tests (Release, 10 Iterationen): direkt bis 15.000 ohne Filter 0,169 s, `parity`
  0,151 s, `residues` 0,197 s, beide 0,231 s; SidePairs bis 20.000 ohne Filter 0,224 s,
  `parity` 0,217 s, `residues` 0,242 s, beide 0,245 s. Der Residuenfilter verlangsamt hier
  beide Modi.

## 2026-12-14 – Untergrenze der kleinsten Kante

- Bewiesen: Bei jedem Ziegel `a > b > c` gilt `c² = (e−a)(e+a) ≥ 2a+1` mit der
  Flächendiagonale `e`, also `c ≥ √(2a+1)` (ebenso `b`). Folgerung: Eine Reihe „ab L“
  stimmt für `a > (L²−1)/2` mit „ab 1“ überein.
- Beobachtet (zentrale Datenbank, 1.884 primitive Ziegel): kleinstes `c/√(2a+1)` = 1,73
  bei (6336, 748, 195); kleinstes `c/a` = 0,00157 bei (27.505.711, 19.483.200, 43.248);
  kleinstes `b/a` = 0,0099 bei (64.886.900, 642.915, 140.448). Eine feste Schranke für
  `b/a` oder `c/a` ist nicht bekannt.
- `--start 1000 --end 2000` alt (alle Kanten ≥ 1000): 4 Ziegel; neu (nur `a`): 13.

## 2026-12-14 – Zentrale Datenbank und Prüfläufe (Release-CLI, 8 Worker)

- Euklid SidePairs bis 20 Mio. in zwei Etappen (1,73 s, 1,79 s) und Gauß direkt bis
  20 Mio. (2,19 s), Bereiche zu 1 Mio.: je 943 primitive Ziegel in 20 Bereichen;
  `bricks` enthält 943 Ziegel, `findings` beide Reihen. Datei 278.528 Byte.
- Prüfläufe, alle Bereiche übereinstimmend: Euklid-Reihe mit Gauß SidePairs (nach
  Ctrl-C mit 1 geprüftem Bereich fortgesetzt, 19 Bereiche in 2,80 s) und Gauß direkt
  (2,25 s); Gauß-Reihe mit Euklid SidePairs (2,71 s). Eigenprüfung der Euklid-Reihe
  mit Hinweis.
- Kontrollwerte ohne Ablage bis 10 Mio. unverändert: 180.953 Ziegel, 26.809.924 Tripel.

## 2026-12-14 – Ergebnisablage in SQLite (Release-CLI, 8 Worker)

- Gleiche Läufe wie mit JSON: bis 10 Mio. in zwei Etappen 704 primitive Ziegel in
  100 Bereichen, identisch mit dem Gesamtlauf; Datei 102.400 Byte (WAL-Modus).
  Läufe 0,87 s und 0,46 s (Kernsuche laut Ablage 0,35 s und 0,44 s).
- Abbruch bis 60 Mio.: Während des Laufs liest `sqlite3` den Bestand (4 Bereiche,
  Lauf `running`); nach Ctrl-C 10 Bereiche und `cancelled`, Fortsetzung ergibt
  1.512 primitive Ziegel in 60 Bereichen.
- Speicherexperiment abgeschlossen; Prototyp unter dem Tag `archive/datenspeicherung`.

## 2026-12-14 – Ergebnisablage als JSON (Release-CLI, 8 Worker)

- Euklid SidePairs bis 10 Mio. in zwei Etappen (5 Mio., dann 10 Mio.): 704 primitive
  Ziegel in 100 Bereichen, identisch mit den primitiven Ziegeln des Gesamtlaufs
  (180.953 Ziegel); Datei 26.109 Byte. Läufe 0,76 s und 0,48 s gegenüber 1,61 s für
  den Gesamtlauf ohne Ablage.
- Abbruch mit Ctrl-C bis 60 Mio.: 9 Bereiche abgelegt, Lauf `cancelled`; Fortsetzung
  ergänzt 9.000.001...60.000.000, danach 1.512 primitive Ziegel in 60 Bereichen.

## 2026-12-14 – Identität, Bereichsabdeckung, Wiederaufnahme

- Primitive Ziegel sind über die kanonischen Kanten eindeutig; Abdeckung wird über
  abgeschlossene Bereichsgrenzen festgehalten, nicht über eine Sortierung.
- Wiederaufnahme braucht die globale Untergrenze: Für `1...240` liegt `(240, 117, 44)`
  im Bereich `200...240`, ein eigener Suchvertrag `200...240` fände ihn nicht.
- SQLite-Prototyp bis 100.000: 65 primitive Ziegel, Datei 32.768 Byte.
- Auswertung: [DatenspeicherungStand](Experimente/DatenspeicherungStand.md).

## 2026-12-14 – Laufzeitniveaus Euklid SidePairs

- Euklid SidePairs (10 Mio., ein Worker) liegt je Build bei ≈ 2,4 s oder ≈ 2,6 s,
  ohne Änderung am Suchcode. Ursache: Registerbelegung der äußeren Skalierschleife;
  `@inline`-Attribute ändern das Niveau nicht.
- Folgerung: Euklid SidePairs nur vorher/nachher unter gleichen Bedingungen vergleichen.
- Auswertung: [EuclidSidePairsLaufzeitniveaus](Experimente/EuclidSidePairsLaufzeitniveaus.md).

## 2026-12-13 – Optionen als Typen (`experiment/addon-modules`)

- Brute-Force-Filter, Gauß-Masken/-Zerlegung und Euklid-Erzeugung als Typen; alle
  Varianten liefern bis 10 Mio. 180.953 Ziegel und 26.809.924 Tripel.
- Euklid `mn-step` ohne messbaren Vorteil; `berggren` bei SidePairs langsamer
  (+11 % im Performance-Schema, +28 % bis 10 Mio.).
- Auswertung: [AddonModulesAuswertung](Experimente/AddonModulesAuswertung.md).

## 2026-12-12 – Gauß ohne Seitenpaartabelle (`experiment/gauss-direct`)

- `gaussian/direct` liefert dieselben Ziegel wie `gaussian/side-pairs`, ist schneller
  und braucht bis 100 Mio. 62 % weniger Speicher (318 statt 842 MB).
- Auswertung: [GaussDirektAuswertung](Experimente/GaussDirektAuswertung.md).

## 2026-12-12 – Generisch gegen existenziell (Lernbeispiel)

- Vereinfachtes Modell, n = 6.000: generisch ≈ 0,026 s, mit `any` und Laufzeitwahl
  ≈ 0,047 s. Grundlage der Regel „keine Existentials in inneren Schleifen“.
- Beispiele: [ProtocolLesson.swift](Experimente/ProtocolLesson.swift),
  [CapabilityLesson.swift](Experimente/CapabilityLesson.swift).

## 2026-12-11 – Add-ons über Hooks (`experiment/addons`)

- Add-ons als Hook-Typen mit eigener Spezialisierung ohne Add-ons (`NoHooks`);
  Filterstatistik kostet etwa das 2,5-Fache der Laufzeit und bekommt eine eigene
  Spezialisierung.
- Auswertung: [AddonsAuswertung](Experimente/AddonsAuswertung.md).

## 2026-12-10 – Flächenerzeuger primitiver Ziegel (Gauß)

- Jede Fläche als `k · w²` mit primitivem Gaußschen Erzeuger `w`; einige Erzeuger
  (z. B. `22+17i`, `59+40i`, `88+7i`) treten gehäuft auf. Grundlinie nach
  Erzeugernorm noch nicht gewichtet.
- Auswertung: [GaussAuswertung](Experimente/GaussAuswertung.md), Programme
  [GaussAuswertung.swift](Experimente/GaussAuswertung.swift) und
  [GaussMessung.swift](Experimente/GaussMessung.swift).
