# Glossar (EulerZiegel)

Single Source of Truth für Begriffe & Namen. Änderungen an Terminologie erfolgen ausschließlich hier. Kurz, präzise, deutsch.

- Hotpath: Kritischer Codepfad mit größtem Zeitanteil. Mit Instruments finden, zuerst optimieren.
- Integer-Sqrt: `integerSquareRoot` korrigiert eine Gleitkommaschätzung per Integer-Division; `perfectSquareRoot` verwirft bis 2^53 nicht ganzzahlige Double-Wurzeln vorab und prüft das gerundete Wurzelquadrat mit Überlauferkennung.
- Kanonische Form: Eindeutige Ordnung, z. B. `A > B > C` für `Brick`. Verhindert Duplikate, vereinfacht Hashing.
- Deterministische Reduktion: Parallele Teilergebnisse in fester Reihenfolge zusammenführen → reproduzierbare Läufe.
- Overflow-Sicherheit: Zwischenwerte (z. B. `b*b + c*c`) dürfen Typ nicht überlaufen; bei Bedarf lokal `UInt128`.
- Leg-Sharing: Brick-Konstruktion mit geteilter Kathete `a` aus zwei pythagoräischen Tripeln; Suche via fixem `a`.
- Euclid-Tripel: Primitive Tripel aus `m>n`, `gcd(m,n)=1`, unterschiedliche Parität: `a=m²−n²`, `b=2mn`, `h=m²+n²`.
- Golden-Run: Referenzlauf (z. B. `a ≤ 10_000`) mit bekannter Trefferzahl/Beispielen für Regressionstests.
- ns/op: Nanosekunden pro Operation. Mikrometrik für Hotpath-Optimierungen.
- mn: Euclid-Parametrisierung (m>n≥1, gcd=1, (m−n) ungerade); optional Skalierung `k`.
- Option (`BrickSearchOptionAxis`, `BrickSearchOptions`): Achse eines Suchwegs mit festen Werten und Standard, z. B. `parity=off|on`; gehört zum Suchvertrag, ändert nie die Ziegel. Brute-Force-Filter prüfen nur notwendige Bedingungen; die anschließende Quadratprüfung ist exakt.
- Suchvertrag (`BrickSearchContract`): Suchweg, vollständige Optionen, Kantengrenzen und Core-Version eines Laufs; `Codable`, an jedem Batch. Grundlage für Herkunft und Vollständigkeit gespeicherter Ergebnisse.
- LegPair: Internes kanonisches Kathetenpaar (`high`, `low`); eine Hypotenuse wird nicht gespeichert.
- EuclidLegPairGenerator: Interner gemeinsamer Generator primitiver Kathetenpaare für beide Euklid-Wege; Skalierung erfolgt in den Suchverfahren.
- EuclidParameters: Interner Werttyp für Euclid-Parameter (`m>n≥1`).
- Gaußsche Zahl (`GaussInt`): Interne komplexe ganze Zahl `re + im·i`. `w²` liefert Euklids Paar: `(m²−n²) + 2mn·i`; die Norm `m²+n²` ist die primitive Hypotenuse.
- Erzeuger `(k, w)`: Eindeutige Herkunft eines Kathetenpaars als `k·w²` mit Skalierung `k = gcd(a, b)` und primitivem `w = m + n·i`.
- GaussianSidePairSearch: Experimentelle interne Seitenpaarsuche; bestimmt die Partner jeder größten Kante aus ihrer Primfaktorzerlegung ohne globale Vorbereitung.
- Unitäre Zerlegung: Aufteilung `x = s·t` mit `gcd(s, t) = 1`; jede Primzahlpotenz geht ganz an `s` oder `t`. Liefert die primitiven Erzeuger einer Kathete ohne Probieren.
- GaussianDirectSearch: Experimentelle interne Direktsuche (`gaussian/direct`); sammelt die Partner einer Kante in einem wiederverwendeten Puffer und prüft sie paarweise, ohne Seitenpaartabelle.
- SegmentedFactorSieve: Internes segmentiertes Sieb des Eratosthenes mit vollständiger Primfaktorzerlegung je Wert eines Bereichs.
- Gaußsche Primzahl: Unzerlegbare Gaußsche Zahl; über 2 liegt `1 + i`, `p ≡ 3 mod 4` bleibt prim, `p ≡ 1 mod 4` zerfällt in `x + y·i` und `y + x·i` mit `x² + y² = p`.
- Einheit: Gaußsche Zahl der Norm 1 (`1, i, −1, −i`); Zerlegungen gelten bis auf eine Einheit `u`.
- GaussianFaceGenerator: Interne Herkunft einer Ziegelfläche: Kathetenpaar, `k`, Erzeuger `w`, Einheit und Gaußsche Primzerlegung von `w`; `Brick.gaussianFaceGenerators` liefert sie für alle drei Flächen.

- Algorithmus: `euclid`, `brute-force` oder `gaussian`; unabhängig vom Ausführungsmodus; Optionen je Verfahren (Euklid `generator`, Brute Force `parity`/`residues`, Gauß `masks`/`factors`).
- Ausführungsmodus: `direct` verwendet die ursprüngliche Referenz, `side-pairs` eine Seitentabelle mit integrierter Ziegelprüfung. Standard ist Euklid/SidePairs.
- SidePair-Erzeugung: Euklid erzeugt Paare über m/n, Brute Force prüft Kathetenpaare direkt. Beide prüfen beim Eintragen eines Paars die dritte Fläche.
- Bereichsverarbeitung: Gemeinsamer Ablauf für disjunkte Bereiche größter Kanten. Kleinere Partner beachten die globalen Grenzen; alle sechs Suchwege unterstützen mehrere Worker und Bereichsgrößen.
- Paritätsfilter (`parity`): Vermeidet bei Brute Force zwei ungerade Kanten; der direkte Weg verwendet Paritätsschritte.
- Residuenfilter (`residues`): Optionaler Modulo-16-Vorfilter für Brute Force, unabhängig von `parity` kombinierbar; anschließend folgt die exakte Quadratprüfung.

- Filtertyp (Brute Force): `CombinedFilter<ParityRule, ResidueRule>`; je Kombination eine Spezialisierung der innersten Schleife. Auswahl einmal je Bereich über `BruteForceOptions.withFilter` mit einer `BruteForceFilterWork`.
- Gauß-Strategie: `CombinedGaussian<GaussianMaskRule, FactorSource>`; Masken `HalfMasks` (Standard) oder `AllMasks`, Zerlegung `SieveFactors` (Standard) oder `TrialFactors`. Wahl über die Optionen `masks` und `factors`.
- Euklid-Erzeugung (`PrimitiveLegPairSource`): `EuclidAllN` (m/n mit Paritäts- und ggT-Prüfung), `EuclidOddStep` (n in Zweierschritten, nur ggT), `BerggrenTree` (drei Matrizen ab (3, 4, 5), ohne ggT); Option `generator`.

- SearchDispatcher: Interne Auswahl und Vorbereitung der Bereichsfunktion.
- Suchweg: Kombination aus Algorithmus und Ausführungsart, z. B. `brute-force/side-pairs`; derzeit sechs Suchwege.
- Suchweg-Beschreibung (`BrickSearchPath`): Öffentliche Beschreibung je Suchweg mit Optionsachsen, wirksamen Add-ons und Phasennamen (`preparationPhase`, `searchPhase`); einzige Quelle für Prüfung, CLI (`--capabilities`, `--option`), GUI und Profil. Entsteht aus den internen Suchweg-Typen (`SearchPath`) und ihren Fähigkeitsprotokollen (`CountsTriplets`, `UsesSidePairTable`, `CountsFilterSteps`); `SearchPaths.all` ist die Liste aller Suchwege.
- Wirkungslos: Eingeschaltetes Add-on, das der gewählte Suchweg nicht unterstützt; das Profil bleibt gültig, CLI und GUI weisen darauf hin (`BrickSearchAddOns.ineffective(for:)`).
- Profilblöcke: `search` (Suchweg und Optionen), `run` (Bereich und Parallelisierung), `addOns` mit `general` (alle Suchwege) und `path` (wegabhängig).
- Add-on-Katalog (`AddOnCatalog`): Beschreibende Daten je Add-on (CLI-Option, GUI-Beschriftung, Art, Profilfeld) außerhalb des Core; Quelle für CLI-Einlesen, `--help` und GUI-Abschnitte.
- Add-on: Optionale, ergebnisneutrale Zusatzleistung eines Suchlaufs (Abbruch innerhalb eines Bereichs, Fortschritt, Tripelzahl, Seitenpaar-Reservierung, Filterstatistik, Signposts); Hauptschalter `enabled`.
- Grundfunktion: Suchweg ohne Add-ons; Abbruch nur noch zwischen Bereichen in `RangeExecutor` und in den Euklid-Vorbereitungen.
- SearchHooks: Interne Einhängepunkte (`step`, `checkpoint`, `reserve`, `finish`, `countFilter`) für Add-ons aller Suchwege. `NoHooks` ergibt die Grundfunktion, `RuntimeHooks` bündelt die Add-ons mit Laufzeitschaltern und setzt sich aus je einem Typ pro Add-on unter `Sources/Core/Search/AddOns/` zusammen; je Suchweg zwei Spezialisierungen. Experiment `experiment/addons`. Filter bleiben Suchvertrag, keine Hooks.
- FilterCountingHooks: Dekorator, der beliebige Hooks um die Filterstatistik ergänzt; nur Brute Force, nur bei eingeschalteter Statistik (dritte Spezialisierung), weil schon eine Laufzeitprüfung je Kandidat die innerste Schleife verlangsamt.
- Filterstatistik (`BrickSearchFilterStatistics`): Beobachtete Arbeit der Brute-Force-Filter je Batch: Kandidaten, Paritäts- und Residuen-Ablehnungen, Quadratprüfungen, Treffer.
- Signposts: Add-on `signposts`; `RangeExecutor` markiert `prepare` und jeden Bereich als `OSSignposter`-Intervall der Kategorie „Points of Interest“ für Instruments.
- Bereichsausführung: `RangeExecutor` startet für `EulerCore.batches` begrenzt viele Worker und liefert fertige Bereiche.
- EuclidDirectSearch / BruteForceDirectSearch: Interne direkte Suchverfahren; gemeinsame Bereichsverwaltung außerhalb der Berechnung.
- BrickSearchBatch: Öffentliches Bereichsergebnis mit Ziegeln und optionaler Tripel-/Seitenpaaranzahl.
