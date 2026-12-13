# Auswertung: Lernübung `experiment/addon-modules`

Stand 2026-12-13. Ziel [VI]: Gemeinsamkeiten der Suchwege an einer Stelle nutzbar
machen, Eigenheiten bei den Suchwegen belassen. Diese Datei sammelt Vorarbeit,
Schritte und Messungen.

## Vorarbeit: Kennzahlen je Suchweg

Quelle: Hook-Aufrufe in `Sources/Core/Search/*Search.swift` (Stand `374de4c`).
Legende: **fällt an** = wird ohnehin berechnet; **ableitbar** = günstig aus
vorhandenen Werten; **Messung** = braucht eigenen Zähler im Hotpath;
**–** = aus dem Ablauf nicht ermittelbar.

| Kennzahl | euclid/direct | euclid/side-pairs | brute-force/direct | brute-force/side-pairs | gaussian/direct | gaussian/side-pairs |
| --- | --- | --- | --- | --- | --- | --- |
| Ziegel je Bereich | fällt an | fällt an | fällt an | fällt an | fällt an | fällt an |
| Abgeschlossene Bereiche | fällt an | fällt an | fällt an | fällt an | fällt an | fällt an |
| Tripel (Seitenpaare) | fällt an (`connected.count`) | ableitbar (Zeilenlängen) | – | ableitbar (Zeilenlängen) | fällt an (Partnerzahl) | ableitbar (Zeilenlängen) |
| Kandidaten | Messung | Messung | Messung (`countFilter`) | Messung (`countFilter`) | Messung | Messung |
| Filter-Ablehnungen | – (keine Filter) | – (keine Filter) | Messung | Messung | – (strukturell, s. u.) | – (strukturell, s. u.) |
| Quadratprüfungen | – (Graph-Lookup) | Messung | Messung | Messung | Messung | Messung |
| Fortschritt | `step` je verbundener Kathete | `step` je primitivem Paar | `step` je `a` | `step` je `a` | `step` je `a` | `step` je `a` |

Beobachtungen:

- Fortschritt zählt je Suchweg andere Einheiten; nur „abgeschlossene Bereiche“
  ist für GUI und CLI überall gleich bedeutsam.
- Die Tripelzahl ist bei Brute Force/Direkt nicht ermittelbar, weil dort keine
  Seitenpaare entstehen.
- Gauß verwirft Kandidaten strukturell (Sieb, Masken je Komplementpaar,
  `low < a`, `low >= minimum`). Zähler dafür wären neue Messungen in
  `forEachPartner` und gehören zu Schritt 3.

## Begriff „Kandidat“ je Suchweg

| Suchweg | Kandidat |
| --- | --- |
| euclid/direct | Paar `(b, c)` verbundener Partner von `a` vor dem Graph-Lookup `b–c` |
| euclid/side-pairs | Skaliertes Paar `(a, b)` vor dem Eintrag, dazu jedes Partnerpaar beim Eintrag |
| brute-force/direct | Flächenpaar vor Residuenfilter und Quadratprüfung (Parität per Schrittweite) |
| brute-force/side-pairs | Ungeprüftes Kathetenpaar `(a, b)` vor Parität, Residuen und Quadratprüfung |
| gaussian/direct | Paar bereits gültiger Partner `(b, c)` einer Kante vor der Prüfung von `b² + c²` |
| gaussian/side-pairs | wie gaussian/direct, beim Eintrag in die Seitenpaartabelle |

Folgerung: Eine gemeinsame Kennzahl „Kandidaten“ ist nur mit Definition je
Suchweg vergleichbar; Schnittstellen sollen sie als wegabhängig führen.

## Schritte

1. Add-on-Katalog (`Sources/Configuration/AddOnCatalog.swift`) – umgesetzt.
   Je Add-on: Core-Fall, CLI-Option, GUI-Beschriftung, Kurzname, GUI-Sichtbarkeit,
   Art (Schalter/Zahl) mit `WritableKeyPath`; JSON-Schlüssel, Standard und
   allgemein/wegabhängig werden abgeleitet. CLI-Einlesen, `--help`,
   Einstellungsübersicht und GUI-Abschnitte nutzen den Katalog; Profilformat
   und Ausgabe unverändert. Ein weiteres Add-on braucht jetzt: Core-Fall,
   Profilfeld, Katalogeintrag (statt fünf verstreuter Stellen). Core unverändert,
   daher kein Hotpath-Einfluss; 243 Tests grün.
2. Add-ons je Datei – umgesetzt. `Sources/Core/Search/AddOns/`:
   `CancellationAddOn`, `ProgressAddOn`, `TripletCountAddOn`,
   `SidePairCapacityAddOn`, `RuntimeHooks` (zusammengesetzt),
   `FilterStatisticsAddOn` (`FilterCountingHooks`, `FilterCounter`).
   `SearchHooks.swift` enthält nur noch Protokoll, `FilterEvent` und `NoHooks`.
   Verhalten unverändert (gleicher Takt 256/4096, gleiche Reihenfolge);
   nicht eingebettete Methoden bleiben als eigene Symbole erhalten
   (`checkCancellation`, `send`, `countRows`, `reserveRow`, `record`).

   Performance-Schema (XCTest, 10 Iterationen, Mittelwert in s), vorher → nachher:

   | Test | vorher | nachher |
   | --- | --- | --- |
   | EuclidDirect | 0,542 | 0,537 |
   | EuclidSidePairs | 0,198 | 0,192 |
   | GaussianDirect | 0,245 | 0,244 |
   | GaussianSidePairs | 0,295 | 0,295 |
   | BruteForceDirect | 1,258 | 1,259 |
   | BruteForceSidePairs | 0,716 | 0,718 |
   | EuclidDirectAddOns | 0,540 | 0,522 |
   | EuclidSidePairsAddOns | 0,196 | 0,191 |
   | GaussianDirectAddOns | 0,242 | 0,244 |
   | GaussianSidePairsAddOns | 0,295 | 0,292 |
   | BruteForceDirectAddOns | 1,261 | 1,275 |
   | BruteForceSidePairsAddOns | 0,717 | 0,710 |
   | BruteForceSidePairsFilterStatistics | 1,713 | 1,697 |

   Alle Abweichungen innerhalb von ±3 %, also im Rauschen; der Schritt bleibt.
   Unabhängig davon liegen `testEuclidSidePairs` und `…AddOns` 31–33 % über
   der gespeicherten Baseline; Klärung siehe unten.

## Euklid/SidePairs gegenüber der Baseline

Die Baseline 0,149 s (`…AddOns` 0,150 s) wurde in `5a6e37d` (2026-12-08) gesetzt
und seitdem nur mitgeführt; die Testgrenzen (1…600.000) sind in allen Ständen
gleich. Gemessen mit `xcodebuild test-without-building`, je Stand eigener
Worktree, drei abwechselnde Läufe (Mittel in s):

| Stand | testEuclidSidePairs | testEuclidSidePairsAddOns |
| --- | --- | --- |
| `ff86fb3` (Schritt 2) | 0,193 | 0,195 |
| `17bd82f` | 0,193 | 0,202 |
| `6258a8b` | 0,191 | 0,193 |
| `69bd064` | 0,192 | 0,194 |
| `dc8f5e6` | 0,191 | – |
| `5a6e37d` (Baseline gesetzt) | 0,190 | – |

Alle Stände liegen gleichauf, auch der Stand, in dem die Baseline entstand.
Es gibt also keine Code-Regression; die Abweichung kommt aus den
Messbedingungen (Baseline vermutlich in Xcode bei anderer Last/Energielage,
hier `xcodebuild`). Die Baseline neu zu setzen entscheidet [VI].
3. Filtertypen je Algorithmus – offen.
4. Fähigkeitsprotokolle – offen.
