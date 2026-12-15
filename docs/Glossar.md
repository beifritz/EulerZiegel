# Glossar (EulerZiegel)

Single Source of Truth für Begriffe & Namen. Änderungen an Terminologie erfolgen ausschließlich hier. Kurz, präzise, deutsch.

- Hotpath: Kritischer Codepfad mit größtem Zeitanteil. Mit Instruments finden, zuerst optimieren.
- Integer-Sqrt: `integerSquareRoot` korrigiert eine Gleitkommaschätzung per Integer-Division; `perfectSquareRoot` verwirft bis 2^53 nicht ganzzahlige Double-Wurzeln vorab und prüft das gerundete Wurzelquadrat mit Überlauferkennung.
- Kanonische Form: Eindeutige Ordnung, z. B. `A > B > C` für `Brick`. Verhindert Duplikate, vereinfacht Hashing.
- Deterministische Reduktion: Parallele Teilergebnisse in fester Reihenfolge zusammenführen → reproduzierbare Läufe.
- Overflow-Sicherheit: Zwischenwerte (z. B. `b*b + c*c`) dürfen Typ nicht überlaufen; bei Bedarf lokal `UInt128`.
- Leg-Sharing: Brick-Konstruktion mit geteilter Kathete `a` aus zwei pythagoräischen Tripeln; Suche via fixem `a`.
- Euclid-Tripel: Primitive Tripel aus `m>n`, `gcd(m,n)=1`, unterschiedliche Parität: `a=m²−n²`, `b=2mn`, `h=m²+n²`.
- Golden-Run: Referenzlauf mit bekannter Trefferzahl für Regressionstests, z. B. `Profiles/CLI-Debug/Golden.json` (Euklid direkt bis 1.000, 10 Ziegel). Kontrollwerte bis 10 Mio.: 180.953 Ziegel, 26.809.924 Tripel.
- ns/op: Nanosekunden pro Operation. Mikrometrik für Hotpath-Optimierungen.
- mn: Euclid-Parametrisierung (m>n≥1, gcd=1, (m−n) ungerade); optional Skalierung `k`.
- Option (`BrickSearchOptionAxis`, `BrickSearchOptions`): Achse eines Suchwegs mit festen Werten und Standard, z. B. `parity=off|on`; gehört zum Suchvertrag, ändert nie die Ziegel. Brute-Force-Filter prüfen nur notwendige Bedingungen; die anschließende Quadratprüfung ist exakt.
- Suchvertrag (`BrickSearchContract`): Suchweg, vollständige Optionen, Kantengrenzen und Core-Version eines Laufs; `Codable`, an jedem Batch. Grundlage für Herkunft und Vollständigkeit gespeicherter Ergebnisse.
- LegPair: Internes kanonisches Kathetenpaar (`high`, `low`); eine Hypotenuse wird nicht gespeichert.
- EuclidLegPairGenerator: Interner gemeinsamer Generator primitiver Kathetenpaare für beide Euklid-Wege; Skalierung erfolgt in den Suchverfahren.
- EuclidParameters: Interner Werttyp für Euclid-Parameter (`m>n≥1`).
- Gaußsche Zahl (`GaussInt`): Interne komplexe ganze Zahl `re + im·i`. `w²` liefert Euklids Paar: `(m²−n²) + 2mn·i`; die Norm `m²+n²` ist die primitive Hypotenuse.
- Erzeuger `(k, w)`: Eindeutige Herkunft eines Kathetenpaars als `k·w²` mit Skalierung `k = gcd(a, b)` und primitivem `w = m + n·i`.
- GaussianSidePairSearch: Interne Seitenpaarsuche (`gaussian/side-pairs`); bestimmt die Partner jeder größten Kante aus ihrer Primfaktorzerlegung ohne globale Vorbereitung.
- Unitäre Zerlegung: Aufteilung `x = s·t` mit `gcd(s, t) = 1`; jede Primzahlpotenz geht ganz an `s` oder `t`. Liefert die primitiven Erzeuger einer Kathete ohne Probieren.
- GaussianDirectSearch: Interne Direktsuche (`gaussian/direct`); sammelt die Partner einer Kante in einem wiederverwendeten Puffer und prüft sie paarweise, ohne Seitenpaartabelle.
- SegmentedFactorSieve: Internes segmentiertes Sieb des Eratosthenes mit vollständiger Primfaktorzerlegung je Wert eines Bereichs.
- Gaußsche Primzahl: Unzerlegbare Gaußsche Zahl; über 2 liegt `1 + i`, `p ≡ 3 mod 4` bleibt prim, `p ≡ 1 mod 4` zerfällt in `x + y·i` und `y + x·i` mit `x² + y² = p`.
- Einheit: Gaußsche Zahl der Norm 1 (`1, i, −1, −i`); Zerlegungen gelten bis auf eine Einheit `u`.
- GaussianFaceGenerator: Interne Herkunft einer Ziegelfläche: Kathetenpaar, `k`, Erzeuger `w`, Einheit und Gaußsche Primzerlegung von `w`; `Brick.gaussianFaceGenerators` liefert sie für alle drei Flächen.

- Algorithmus: `euclid`, `brute-force` oder `gaussian`; unabhängig vom Ausführungsmodus; Optionen je Verfahren (Euklid `generator`, Brute Force `parity`/`residues`, Gauß `masks`/`factors`).
- Ausführungsmodus: `direct` prüft je größter Kante die Partner unmittelbar ohne Seitenpaartabelle, `side-pairs` trägt Paare in eine Seitenpaartabelle mit integrierter Ziegelprüfung ein. Standard ist Euklid/SidePairs. Unabhängige Referenz ist `brute-force/direct`.
- SidePair-Erzeugung: Euklid skaliert primitive Paare, Brute Force prüft Kathetenpaare direkt, Gauß bestimmt die Partner aus der Primfaktorzerlegung. Alle prüfen beim Eintragen eines Paars die dritte Fläche (`SidePairTable.add`).
- Bereichsauswahl: Ausgewählte Bereiche größter Kanten `a` (`BrickSearchConfiguration.selection`, CLI `--ranges`, Profil `run.ranges`); einziger Weg, Bereiche zu wählen.
- Kleinste Kante (`minEdge`): Globale Untergrenze aller Kanten, d. h. `c ≥ minEdge` (CLI `--min-edge`, Profil `run.minEdge`, Core `from:`); Standard 1. Ein Wert über 1 bildet eine eigene Ergebnisreihe. Die globale Untergrenze bleibt für alle Kanten maßgeblich; Suchvertrag und Vorbereitung sind dieselben wie beim Gesamtlauf.
- Bereichsverarbeitung: Gemeinsamer Ablauf für disjunkte Bereiche größter Kanten. Kleinere Partner beachten die globalen Grenzen; alle sechs Suchwege unterstützen mehrere Worker und Bereichsgrößen.
- Ergebnisablage: Ablage von Läufen, abgeschlossenen Bereichen und primitiven Ziegeln beliebig vieler Ergebnisreihen über die Core-Protokolle `BrickSearchStore` und `BrickSearchCheckStore`; Umsetzung `BrickStoreSQLite` (SQLite, CLI `--store`).
- Zentrale Datenbank: Ablage für `--store` ohne Pfad, standardmäßig `~/Library/Application Support/EulerZiegel/EulerZiegel.sqlite`; Ort über `EULERZIEGEL_STORE` ersetzbar (`StoreLocation`).
- Dev-Datenbank: `<Projekt>/Daten/dev.sqlite` für `develop` und Experimente ohne Schemaänderung; von git ausgenommen, von den CLI-Schemes über `EULERZIEGEL_STORE` gesetzt.
- Fund: Zuordnung eines primitiven Ziegels zu der Reihe und dem Bereich, in dem ein Suchlauf ihn gefunden hat (Tabelle `findings`); jeder Ziegel steht einmal in `bricks`.
- Prüflauf: Lauf eines Prüfverfahrens, das abgelegte Bereiche einer Reihe nachrechnet und je Bereich mit dem Bestand vergleicht (`StoredCheck`, CLI `--check`); abgelegt wird nur das Ergebnis (`BrickSearchCheck`: übereinstimmend oder fehlende/überzählige Ziegel), nicht die Funde des Prüfers.
- Ergebnisreihe: Suchweg, vollständige Optionen und globale Untergrenze (`BrickSearchContract.series`); Läufe derselben Reihe setzen einen Bestand fort, die Obergrenze darf wachsen (`canContinue`).
- Abdeckung: Abgeschlossene Bereiche größter Kanten (`BrickSearchCoverage`); Lücken ergeben sich aus diesen Grenzen, nicht aus einer Sortierung.
- Lauf: Einzelne Ausführung mit Kennung, Profilname, Suchvertrag, Git-Stand des Builds (`EulerCore.gitRevision`), Start, Dauer und Status (`BrickSearchRun`); abgelegte Bereiche verweisen darauf.
- Paritätsfilter (`parity`): Vermeidet bei Brute Force zwei ungerade Kanten; der direkte Weg verwendet Paritätsschritte, die Filterstatistik zählt die dabei übersprungenen Paare als Kandidat und Paritätsablehnung.
- Residuenfilter (`residues`): Optionaler Modulo-16-Vorfilter für Brute Force, unabhängig von `parity` kombinierbar; anschließend folgt die exakte Quadratprüfung.

- Filtertyp (Brute Force): `CombinedFilter<ParityRule, ResidueRule>`; je Kombination eine Spezialisierung der innersten Schleife. Auswahl einmal je Bereich über `BruteForceOptions.withFilter` mit einer `BruteForceFilterWork`.
- Gauß-Strategie: `CombinedGaussian<GaussianMaskRule, FactorSource>`; Masken `HalfMasks` (Standard) oder `AllMasks`, Zerlegung `SieveFactors` (Standard) oder `TrialFactors`. Wahl über die Optionen `masks` und `factors`.
- Euklid-Erzeugung (`PrimitiveLegPairSource`): `EuclidAllN` (m/n mit Paritäts- und ggT-Prüfung), `EuclidOddStep` (n in Zweierschritten, nur ggT), `BerggrenTree` (drei Matrizen ab (3, 4, 5), ohne ggT); Option `generator`.

- SearchDispatcher: Interne Auswahl und Vorbereitung der Bereichsfunktion.
- SearchPath: Internes Protokoll je Suchweg-Typ (Name, Optionsachsen, Phasennamen, `prepareRun`, `scanRange`); Fähigkeiten über Markerprotokolle. Liste aller Typen: `SearchPaths.all`.
- SidePairTable: Interne Seitenpaartabelle je Bereich (eine Zeile je größter Kante); `scan` ist das gemeinsame Gerüst aller SidePairs-Wege, `add` trägt ein Paar ein und prüft dabei auf Ziegel.
- SidePairSource: Internes Protokoll der Paarquelle je Verfahren für `SidePairTable.scan` (`EuclidScaledPairs`, `BruteForcePairs<F>`, `GaussianPartners<S>`).
- `…Work`-Muster: Ein Typ wie `BruteForceFilterWork` oder `GaussianStrategyWork` wird einmal zur Laufzeit gewählt und ruft eine generische Funktion mit konkreten Typen auf; so bleiben innere Schleifen spezialisiert.
- Suchweg: Kombination aus Algorithmus und Ausführungsart, z. B. `brute-force/side-pairs`; derzeit sechs Suchwege.
- Suchweg-Beschreibung (`BrickSearchPath`): Öffentliche Beschreibung je Suchweg mit Optionsachsen, wirksamen Add-ons und Phasennamen (`preparationPhase`, `searchPhase`); einzige Quelle für Prüfung, CLI (`--capabilities`, `--option`), GUI und Profil. Entsteht aus den internen Suchweg-Typen (`SearchPath`) und ihren Fähigkeitsprotokollen (`CountsTriplets`, `UsesSidePairTable`, `CountsFilterSteps`); `SearchPaths.all` ist die Liste aller Suchwege.
- Wirkungslos: Eingeschaltetes Add-on, das der gewählte Suchweg nicht unterstützt; das Profil bleibt gültig, CLI und GUI weisen darauf hin (`BrickSearchAddOns.ineffective(for:)`).
- Profilblöcke: `search` (Suchweg und Optionen), `run` (Bereich und Parallelisierung), `addOns` mit `general` (alle Suchwege) und `path` (wegabhängig).
- Add-on-Katalog (`AddOnCatalog`): Beschreibende Daten je Add-on (CLI-Option, GUI-Beschriftung, Art, Profilfeld) außerhalb des Core; Quelle für CLI-Einlesen, `--help` und GUI-Abschnitte.
- Add-on: Optionale, ergebnisneutrale Zusatzleistung eines Suchlaufs (Abbruch innerhalb eines Bereichs, Fortschritt, Tripelzahl, Seitenpaar-Reservierung, Filterstatistik, Signposts); Hauptschalter `enabled`.
- Grundfunktion: Suchweg ohne Add-ons; Abbruch nur noch zwischen Bereichen in `RangeExecutor` und in den Euklid-Vorbereitungen.
- SearchHooks: Interne Einhängepunkte (`step`, `checkpoint`, `reserve`, `finish`, `countFilter`) für Add-ons aller Suchwege. `NoHooks` ergibt die Grundfunktion, `RuntimeHooks` bündelt die Add-ons mit Laufzeitschaltern und setzt sich aus je einem Typ pro Add-on unter `Sources/Core/AddOns/` zusammen; je Suchweg zwei Spezialisierungen. Filter bleiben Suchvertrag, keine Hooks.
- FilterCountingHooks: Dekorator, der beliebige Hooks um die Filterstatistik ergänzt; Brute Force und Gauß, nur bei eingeschalteter Statistik (dritte Spezialisierung), weil schon eine Laufzeitprüfung je Kandidat die innerste Schleife verlangsamt.
- Filterstatistik (`BrickSearchFilterStatistics`): Beobachtete Arbeit eines Suchwegs je Batch; jeder Suchweg füllt seine Gruppe. Brute Force: Kandidaten, Paritäts- und Residuen-Ablehnungen, Quadratprüfungen, Treffer. Gauß: Skalierungen (davon unbrauchbar), Masken (davon verworfen), Partner, größere Gegenkatheten, Partner unter der Untergrenze, Paarprüfungen, Treffer.
- Signposts: Add-on `signposts`; `RangeExecutor` markiert `prepare` und jeden Bereich als `OSSignposter`-Intervall der Kategorie „Points of Interest“ für Instruments.
- Bereichsausführung: `RangeExecutor` startet für `EulerCore.batches` begrenzt viele Worker und liefert fertige Bereiche.
- Direkte Suchwege (`EuclidDirectSearch`, `BruteForceDirectSearch`, `GaussianDirectSearch`): Prüfen ohne Seitenpaartabelle; Euklid direkt nutzt einen global vorbereiteten Tripelgraphen, Brute Force direkt ist die unabhängige Referenz. Die Bereichsverwaltung liegt außerhalb in `RangeExecutor`.
- BrickSearchBatch: Öffentliches Bereichsergebnis mit Ziegeln und optionaler Tripel-/Seitenpaaranzahl.
