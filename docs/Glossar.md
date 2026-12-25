# Glossar (EulerZiegel)

Single Source of Truth für Begriffe & Namen. Änderungen an Terminologie erfolgen ausschließlich hier. Kurz, präzise, deutsch.

Fachbegriff und deutscher Begriff: Ein Eintrag nennt nach dem deutschen Begriff in Klammern
den englischen Fachbegriff, wo es einen gibt, z. B. „Abdeckung (engl. *coverage*)“. Beide
gelten im Gespräch gleichwertig. Die Oberfläche verwendet den deutschen Begriff, der Code den
englischen. Die englische Angabe ist zugleich die Vorlage für spätere Übersetzungen.

- Namensraum `EulerCore`: Öffentliche Fassade und Typen des Core ohne Präfix (`EulerCore.Configuration`, `.Path`, `.Options`, `.Progress`, `.Batch`, `.Contract`, `.Coverage`, `.Check` …); Dateien in `Core/API` heißen wie der Typ (`Path.swift`). `Brick` und `Edge` bleiben auf oberster Ebene. Storage ohne Präfix: `SQLiteStore`, `SearchStore`, `CheckStore`, `SearchRun`, `SearchRunStatus`.
- Namensraum `AddOns` (intern): Add-on-Typen des Core ohne Suffix (`AddOns.Cancellation`, `.Progress`, `.TripletCount`, `.SidePairCapacity`, `.FilterCountingHooks`, `.FilterCounter`, `.RuntimeHooks`); Dateien in `Core/AddOns` heißen wie das Add-on (`Progress.swift`). Öffentliche Schalter bleiben `EulerCore.AddOns`.
- Namensräume der Verfahren (intern): `BruteForce`, `Euclid`, `Gaussian` mit Suchwegen, Regeln, Strategien und Optionen (`BruteForce.DirectSearch`, `BruteForce.Options`, `Euclid.AllN`, `Gaussian.StrategyWork` …). Dateinamen behalten das Verfahrenspräfix (`GaussianStrategies.swift`), weil gleichnamige Dateien in einem Modul nicht bauen. `GaussInt` bleibt auf oberster Ebene.
- Hotpath: Kritischer Codepfad mit größtem Zeitanteil. Mit Instruments finden, zuerst optimieren.
- Integer-Sqrt: `integerSquareRoot` korrigiert eine Gleitkommaschätzung per Integer-Division; `perfectSquareRoot` verwirft bis 2^53 nicht ganzzahlige Double-Wurzeln vorab und prüft das gerundete Wurzelquadrat mit Überlauferkennung.
- Kanonische Form: Eindeutige Ordnung, z. B. `A > B > C` für `Brick`. Verhindert Duplikate, vereinfacht Hashing.
- Deterministische Reduktion: Parallele Teilergebnisse in fester Reihenfolge zusammenführen → reproduzierbare Läufe.
- Overflow-Sicherheit: Zwischenwerte (z. B. `b*b + c*c`) dürfen Typ nicht überlaufen; bei Bedarf lokal `UInt128`.
- Partner: Die andere Kathete `b` zu einer festen Kathete `a`, sodass `a² + b²` eine Quadratzahl ist. Für die Suche zählen nur Partner `b < a` oberhalb der Untergrenze; zwei Partner `b > c` von `a` ergeben einen Ziegel, wenn auch `b² + c²` eine Quadratzahl ist. Nicht verwechseln mit dem b-Kandidaten der Brute-Force-Schleife (Hook `partner`), der erst geprüft wird.
- Leg-Sharing: Brick-Konstruktion mit geteilter Kathete `a` aus zwei pythagoräischen Tripeln; Suche via fixem `a`.
- Euclid-Tripel: Primitive Tripel aus `m>n`, `gcd(m,n)=1`, unterschiedliche Parität: `a=m²−n²`, `b=2mn`, `h=m²+n²`.
- Golden-Run: Referenzlauf mit bekannter Trefferzahl für Regressionstests, z. B. `Profiles/CLI-Debug/Golden.json` (Euklid direkt bis 1.000, 5 primitive Ziegel). Kontrollwerte bis 10 Mio.: 704 primitive Ziegel, 20.107.366 Tripel (ohne Kathete ≡ 2 mod 4); bis 20.000: 29 Ziegel.
- ns/op: Nanosekunden pro Operation. Mikrometrik für Hotpath-Optimierungen.
- mn: Euclid-Parametrisierung (m>n≥1, gcd=1, (m−n) ungerade); optional Skalierung `k`.
- Option (`EulerCore.OptionAxis`, `EulerCore.Options`): Achse eines Suchwegs mit festen Werten und Standard, z. B. `parity=off|on`; gehört zum Suchvertrag, ändert nie die Ziegel. Brute-Force-Filter prüfen nur notwendige Bedingungen; die anschließende Quadratprüfung ist exakt.
- Suchvertrag (`EulerCore.Contract`): Suchweg, vollständige Optionen, Kantengrenzen und Core-Version eines Laufs; `Codable`, an jedem Batch. Grundlage für Herkunft und Vollständigkeit gespeicherter Ergebnisse.
- LegPair: Internes kanonisches Kathetenpaar (`high`, `low`); eine Hypotenuse wird nicht gespeichert.
- Euclid.LegPairGenerator: Interner gemeinsamer Generator primitiver Kathetenpaare für beide Euklid-Wege; Skalierung erfolgt in den Suchverfahren.
- Euclid.Parameters: Interner Werttyp für Euclid-Parameter (`m>n≥1`).
- Gaußsche Zahl (`GaussInt`): Interne komplexe ganze Zahl `re + im·i`. `w²` liefert Euklids Paar: `(m²−n²) + 2mn·i`; die Norm `m²+n²` ist die primitive Hypotenuse.
- Erzeuger `(k, w)`: Eindeutige Herkunft eines Kathetenpaars als `k·w²` mit Skalierung `k = gcd(a, b)` und primitivem `w = m + n·i`.
- Gaussian.SidePairSearch: Interne Seitenpaarsuche (`gaussian/side-pairs`); bestimmt die Partner jeder größten Kante aus ihrer Primfaktorzerlegung ohne globale Vorbereitung.
- Unitäre Zerlegung: Aufteilung `x = s·t` mit `gcd(s, t) = 1`; jede Primzahlpotenz geht ganz an `s` oder `t`. Liefert die primitiven Erzeuger einer Kathete ohne Probieren.
- Gaussian.DirectSearch: Interne Direktsuche (`gaussian/direct`); sammelt die Partner einer Kante in einem wiederverwendeten Puffer und prüft sie paarweise, ohne Seitenpaartabelle.
- Block (Siebblock): Teilbereich größter Kanten eines Pakets mit höchstens 65.536 Kanten, für den Gauß die Primfaktoren in einem segmentierten Sieb vorbereitet. Begrenzt nur den Speicher; keine Liefer- oder Ablageeinheit wie Paket oder Teilstück.
- SegmentedFactorSieve: Internes segmentiertes Sieb des Eratosthenes mit vollständiger Primfaktorzerlegung je Wert eines Bereichs.
- Gaußsche Primzahl: Unzerlegbare Gaußsche Zahl; über 2 liegt `1 + i`, `p ≡ 3 mod 4` bleibt prim, `p ≡ 1 mod 4` zerfällt in `x + y·i` und `y + x·i` mit `x² + y² = p`.
- Einheit: Gaußsche Zahl der Norm 1 (`1, i, −1, −i`); Zerlegungen gelten bis auf eine Einheit `u`.
- GaussianFaceGenerator: Interne Herkunft einer Ziegelfläche: Kathetenpaar, `k`, Erzeuger `w`, Einheit und Gaußsche Primzerlegung von `w`; `Brick.gaussianFaceGenerators` liefert sie für alle drei Flächen (Analysewerkzeug im Test-Target, `Tests/UnitTests/GaussianAnalysis.swift`).

- Algorithmus: `euclid`, `brute-force` oder `gaussian`; unabhängig vom Ausführungsmodus; Optionen je Verfahren (Euklid `generator`, Brute Force `parity`/`residues`, Gauß `masks`/`factors`).
- Ausführungsmodus: `direct` prüft je größter Kante die Partner unmittelbar ohne Seitenpaartabelle, `side-pairs` trägt Paare in eine Seitenpaartabelle mit integrierter Ziegelprüfung ein. Standard ist Gauß direkt. Ohne Modus gilt der bevorzugte Weg (`PreferredSearchPath`), bei Euklid und Brute Force jeweils SidePairs. Unabhängige Referenz ist `brute-force/direct`.
- Primitiver Ziegel: Der ggT aller drei Kanten ist 1. Einzelne Flächen dürfen nichtprimitive Tripel sein. Genau eine Kante ist ungerade, die beiden geraden sind durch 4 teilbar.
- Nur primitive Ziegel: Der Core meldet ausschließlich primitive Ziegel; Vielfache bildet der Aufrufer selbst (`Brick.multiples(upTo:)`).
- Schnellpfad (`SearchesPrimitiveBricks`): Alle SidePairs-Wege und Gauß direkt nutzen die Parität vor der Diagonalprüfung und testen den ggT bei Treffern. Euklid direkt und Brute Force direkt suchen alle Ziegel; der Dispatcher filtert ihr Bereichsergebnis (unabhängige Gegenprobe).
- Kantenkombination (engl. *edge combination*, Spitzname Zuckerwürfel, ZW): Eine Wahl `1 ≤ c < b < a ≤ x` aus dem kombinatorischen Suchraum, gleich ob geprüft oder mathematisch ausgeschlossen; weder Ziegel noch Prüfschritt. Anzahl `C(x,3)`, für größte Kanten `L…U` `C(U,3) − C(L−1,3)`. Nicht verwechseln mit pythagoreischen Tripeln (Tripelzahl).
- Suchraumleistung (engl. *search-space throughput*): Abgearbeitete Kantenkombinationen je Sekunde (Kombinationen/s, ZW/s) = Schritte/s × Kantenkombinationen je Schritt. Keine Hardwarekonstante; wächst mit der größten Kante und ist nur bei gleichem Bereich, Suchweg, Rechner und Workerzahl vergleichbar. Siehe [Suchraumanalyse](Experimente/Suchraumanalyse/README.md#suchraumleistung).
- Tripelzahl: Anzahl der Seitenpaare ohne Kathete `≡ 2 (mod 4)`, d. h. der Paare, die in einem primitiven Ziegel vorkommen können; auf allen Suchwegen gleich.
- SidePair-Erzeugung: Euklid skaliert primitive Paare, Brute Force prüft Kathetenpaare direkt, Gauß bestimmt die Partner aus der Primfaktorzerlegung. Alle prüfen beim Eintragen eines Paars die dritte Fläche (`SidePairTable.add`).
- Bereichsauswahl (sichtbar „Auswahl“): Ausgewählte Bereiche größter Kanten `a` (`EulerCore.Configuration.selection`, CLI `--ranges`, Profil `run.ranges`); einziger Weg, Bereiche zu wählen.
- Batch (Arbeitspaket, kurz Paket): Ausführungseinheit eines Laufs; `RangeExecutor` zerlegt die Bereichsauswahl in Bereiche größter Kanten zu höchstens der Paketgröße und liefert je Batch ein `EulerCore.Batch`. Fortschrittsanzeigen in CLI und GUI zählen Pakete.
- Teilstück (engl. *chunk*): Teil eines Pakets, den der Core mit `RunControl` im Liefertakt (`tick`, Standard 1 s) als eigenen Batch liefert; ohne Steuerung ist jedes Paket ein Batch. Eine angeforderte Pause wartet auf die vergebenen Teilstücke (`RunControl.outstandingChunks`).
- Paketraster: Einteilung der größten Kanten ab 1 in Pakete gleicher Größe. Auswahlgrenzen und Lücken kürzen Randpakete. Bestandsbereiche bleiben unabhängig vom Raster.
- Priorität (engl. *priority*): Task-Priorität der Rechentasks eines Laufs mit drei Stufen: „Vordergrund“ (`foreground`, `.userInitiated`), „Nebenher“ (`alongside`, `.utility`) und „Hintergrund“ (`idle`, `.background`; macOS rechnet dann nur auf den Effizienzkernen). Swift `EulerCore.Priority`, CLI `--priority`, Profil `run.priority`. Ausführungsparameter, kein Teil des Suchvertrags.
- Paketgröße: Sichtbarer Name der Größe eines Pakets in größten Kanten (CLI `--range-size`, Profil `run.rangeSize`, Core `rangeSize`). Paketgröße und Workerzahl sind Ausführungsparameter, kein Teil des Suchvertrags.
- Paketzeit (engl. *package time*): Dauer eines Pakets von der Übernahme durch einen Worker bis zur Lieferung. Die Core-Anzeige urteilt danach über schnelle Pakete: langsam, sobald ein aktives Paket 1 s erreicht oder nach der ersten vollen Welle (so viele Pakete wie Worker) die mittlere Paketzeit darüber liegt.
- Drehzahlmesser (engl. *tachometer*): Anzeige der Kanten/s in der Ziegelzeile der Core-Anzeige, unabhängig von der Workerzahl; bei schnellen Paketen mit Hase.
- Balkenschalter (engl. *bars toggle*; Swift `CoreActivityView.BarsMode`): Schalter am Ende der Zeile „Pakete“ für die Balken je Worker, reihum „auto“ → „an“ → „aus“. „auto“ zeigt die Balken, sobald die Paketzeit 1 s erreicht, und bleibt bis Laufende dabei; vor dem ersten Urteil aus. Die Wahl bleibt über Neustarts erhalten.
- Kantengrenze (engl. *maximum edge*): Größte zulässige Kante `a` im Core (`EulerCore.maximumEdge`); eine Konfiguration darüber lehnt der Core ab.
- Bestandsbereich (abgelegter Bereich, sichtbar „Bereich“): Zeile in `ranges`; zusammenhängendes Stück der Abdeckung aus einem Lauf. Angrenzende Bereiche desselben Laufs werden beim Ablegen vereinigt, die Paketgröße hinterlässt keine Spur. Bereiche verschiedener Läufe bleiben getrennt.
- Berechnet / gesichert: Ein Ergebnis ist berechnet, sobald der Core es geliefert hat (`computed`), und gesichert, sobald es in der Ablage steht (`saved`). Der Schreibpuffer (`WriteBuffer`) sichert nach Frist (Standard 10 s), bei vollem Puffer, bei bestätigter Pause und am Ende. Nur Gesichertes zählt für die Abdeckung (`Coverage`).
- Bestand: Alle abgelegten Bereiche und Ziegel einer Reihe in der Ablage.
- Aussage: Ergebnis eines Bereichs größter Kanten unter einem Suchvertrag: „a ∈ [x, y] enthält genau diese primitiven Ziegel“ (`EulerCore.Batch`). Der Core erzeugt Aussagen, die Ablage verwaltet ihre Gültigkeit (berechnet, gesichert, bestätigt). Aussagen sind in a teilbar und in `minEdge` einschränkbar ([Entwurf Paketraster](Entwuerfe/Paketraster.md)).
- Bestätigt: Gesicherte Kanten, die übereinstimmende Prüfungen eines anderen Suchwegs überdecken; gezählt in Kanten, GUI „bestanden“.
- Bereichsverarbeitung: Gemeinsamer Ablauf für disjunkte Bereiche größter Kanten. Kleinere Partner beachten die globalen Grenzen; alle sechs Suchwege unterstützen mehrere Worker und Paketgrößen.
- Ergebnisablage: Ablage von Läufen, abgeschlossenen Bereichen und primitiven Ziegeln beliebig vieler Ergebnisreihen über die Protokolle `SearchStore` und `CheckStore` in `Sources/Storage` (der Core liefert Suchvertrag, Abdeckung und Vergleich); Umsetzung `SQLiteStore` (SQLite, CLI `--store`).
- Datenbank (engl. *database*; sichtbares Wort): CLI, GUI und Bedienteile des README sprechen nur von der Datenbank, z. B. „Neue Datenbank…“, „In Datenbank speichern“, „Keine Datenbank geöffnet“. „Ablage“ (engl. *store*; Swift `SearchStore`, `SQLiteStore`) bleibt Fachbegriff in Doku und Code, weil das macOS-Menü *File* auf Deutsch selbst „Ablage“ heißt. [VI]
- Zentrale Datenbank: Ablage für `--store` ohne Pfad, standardmäßig `~/Library/Application Support/EulerZiegel/EulerZiegel.sqlite`; Ort über `EULERZIEGEL_STORE` ersetzbar (`StoreLocation`).
- Dev-Datenbank: `<Projekt>/Daten/dev.sqlite` für `develop` und Experimente ohne Schemaänderung; von git ausgenommen, von den CLI-Schemes über `EULERZIEGEL_STORE` gesetzt.
- Fund: Zuordnung eines primitiven Ziegels zu der Reihe, in der ein Suchlauf ihn gefunden hat (Tabelle `findings`); der Bereich folgt aus der größten Kante `a`. Jeder Ziegel steht einmal in `bricks`.
- Lauftyp: Suchlauf, Prüflauf oder Nachprüfung. Nicht zu verwechseln mit dem Ausführungsmodus (`direct`/`side-pairs`).
- Suchlauf: Lauf, der neue Ziegel sucht und seine Funde in abgelegten Bereichen einer Reihe ablegt (`StoredSearch`, CLI `--store`, GUI „Scan“).
- Nachprüfung: Prüflauf, der auch bereits bestandene Bereiche erneut prüft, z. B. als Wiederholungsmessung (`recheck`, CLI `--recheck`, GUI „Bestandene Bereiche erneut prüfen“).
- Prüflauf: Lauf eines Prüfverfahrens, das die Abdeckung einer Reihe nachrechnet und je eigenem Paket (Prüfpaket) mit dem Bestand vergleicht (`StoredCheck`, CLI `--check`); abgelegt wird nur das Ergebnis (`EulerCore.Check`: übereinstimmend oder fehlende/überzählige Ziegel), nicht die Funde des Prüfers.
- Ergebnisreihe (sichtbar „Reihe“): Suchweg, vollständige Optionen und globale Untergrenze (`EulerCore.Contract.series`); Läufe derselben Reihe setzen einen Bestand fort, die Obergrenze darf wachsen.
- Grundprofil (engl. *base profile*): Suchweg, Optionen und kleinste Kante, die eine Reihe festlegen; Profilblock `search` (`RunProfile.Search`), GUI-Abschnitt „Grundprofil (Reihe)“. `--continue <id|Name>` übernimmt es aus der Datenbank. Gegenstück sind Bereiche und Ausführungsparameter.
- Abdeckung: Abgeschlossene Bereiche größter Kanten (`EulerCore.Coverage`); Lücken ergeben sich aus diesen Grenzen, nicht aus einer Sortierung.
- Lücke (engl. *gap*): Nicht abgedeckter Bereich einer Reihe zwischen ihrer Untergrenze und ihrer größten gesicherten Kante (`SQLiteStore.gaps(series:)`, `--gaps`); angrenzende Bereiche verschiedener Läufe bilden keine Lücke. „Offene Kanten“ zählt die Kanten in den Lücken.
- Bereichsreservierung (engl. *range reservation*): Im Prozess vorgemerkte Bereiche eines laufenden Suchlaufs je Datenbankdatei und Reihe (`SearchReservations`); gleichzeitige Läufe anderer Fenster rechnen sie nicht. Nicht verwechseln mit der Seitenpaar-Reservierung (`sidePairCapacity`).
- Sicherung (engl. *backup*): Geprüfte, eigenständige Kopie einer Datenbank im laufenden Betrieb (`SQLiteStore.backup(to:)`, `--backup`, „Datenbank sichern…“). Nicht verwechseln mit „Sichern“ der Scan-Ergebnisse in die Datenbank.
- Zeitbudget (engl. *time limit*): Höchste aktive Laufzeit eines Suchlaufs (`run.timeLimit`, `--time-limit`); danach endet er wie mit Stop. Bestätigte Pausen zählen nicht.
- Lauf: Einzelne Ausführung mit Kennung, Profilname, Suchvertrag, Git-Stand des Builds (`EulerCore.gitRevision`), Start, Dauer und Status (`SearchRun`); abgelegte Bereiche verweisen darauf.
- Laufart (engl. *run kind*): „Suchlauf“ oder „Prüflauf“ (`runs.kind` = `search`/`check`); im Profil wählt sie, ob ein Lauf sucht oder eine Reihe prüft.
- Dynamische Unterkante (`lowerBound`): Brute Force überspringt vor der Paritätsprüfung mathematisch unmögliche Partner. Die Statistik zählt diese Paare als Kandidaten und unter „Unterkante“. Das Profilminimum `minEdge` gilt unabhängig davon. Standard `off` (bis Core 0.18 `on`).
- Paritätsfilter (`parity`): Vermeidet bei Brute Force zwei ungerade Kanten; der direkte Weg verwendet Paritätsschritte, die Filterstatistik zählt die dabei übersprungenen Paare als Kandidat und Paritätsablehnung.
- Residuenfilter (`residues`): Optionaler Modulo-16-Vorfilter für Brute Force, unabhängig von `parity` kombinierbar; anschließend folgt die exakte Quadratprüfung.

- Filtertyp (Brute Force): `BruteForce.CombinedFilter<BruteForce.LowerBoundRule, BruteForce.ParityRule, BruteForce.ResidueRule>`; je Kombination eine Spezialisierung der innersten Schleife. Auswahl einmal je Bereich über `BruteForce.Options.withFilter` mit einer `BruteForce.FilterWork`.
- Gauß-Strategie: `Gaussian.CombinedStrategy<Gaussian.MaskRule, Gaussian.FactorSource>`; Masken `Gaussian.HalfMasks` (Standard) oder `Gaussian.AllMasks`, Zerlegung `Gaussian.SieveFactors` (Standard) oder `Gaussian.TrialFactors`. Wahl über die Optionen `masks` und `factors`.
- Euklid-Erzeugung (`Euclid.PrimitiveLegPairSource`): `Euclid.AllN` (m/n mit Paritäts- und ggT-Prüfung), `Euclid.OddStep` (n in Zweierschritten, nur ggT), `Euclid.BerggrenTree` (drei Matrizen ab (3, 4, 5), ohne ggT); Option `generator`.

- SearchDispatcher: Interne Auswahl und Vorbereitung der Bereichsfunktion.
- SearchPath: Internes Protokoll je Suchweg-Typ (Name, Optionsachsen, Phasennamen, `prepareRun`, `scanRange`); Fähigkeiten über Markerprotokolle. Liste aller Typen: `SearchPaths.all`.
- SidePairTable: Interne Seitenpaartabelle je Bereich mit getrennten ungeraden und geraden Partnerlisten je größter Kante. Bei ungerader größter Kante werden zwei gerade Partner kombiniert, sonst ein ungerader und ein gerader; `add` trägt ein Paar ein und prüft dabei auf primitive Ziegel.
- `…Work`-Muster: Ein Typ wie `BruteForce.FilterWork` oder `Gaussian.StrategyWork` wird einmal zur Laufzeit gewählt und ruft eine generische Funktion mit konkreten Typen auf; so bleiben innere Schleifen spezialisiert.
- Suchweg: Kombination aus Algorithmus und Ausführungsart, z. B. `brute-force/side-pairs`; derzeit sechs Suchwege.
- Suchweg-Beschreibung (`EulerCore.Path`): Öffentliche Beschreibung je Suchweg mit Optionsachsen, wirksamen Add-ons und Phasennamen (`preparationPhase`, `searchPhase`); einzige Quelle für Prüfung, CLI (`--capabilities`, `--option`), GUI und Profil. Entsteht aus den internen Suchweg-Typen (`SearchPath`) und ihren Fähigkeitsprotokollen (`CountsTriplets`, `UsesSidePairTable`, `CountsFilterSteps`, `SearchesPrimitiveBricks`, `PreferredSearchPath`); `SearchPaths.all` ist die Liste aller Suchwege.
- Wirkungslos: Eingeschaltetes Add-on, das der gewählte Suchweg nicht unterstützt; das Profil bleibt gültig, CLI und GUI weisen darauf hin (`EulerCore.AddOns.ineffective(for:)`).
- Profilblöcke: `search` (Suchweg und Optionen), `run` (Bereich und Parallelisierung), `addOns` mit `general` (alle Suchwege) und `path` (wegabhängig).
- Add-on-Katalog (`AddOnCatalog`): Beschreibende Daten je Add-on (CLI-Option, GUI-Beschriftung, Art, Profilfeld) außerhalb des Core; Quelle für CLI-Einlesen, `--help` und GUI-Abschnitte.
- Add-on: Optionale, ergebnisneutrale Zusatzleistung eines Suchlaufs (Abbruch innerhalb eines Bereichs, Fortschritt, Tripelzahl, Seitenpaar-Reservierung, Filterstatistik, Signposts); Hauptschalter `enabled`.
- Grundfunktion: Suchweg ohne Add-ons; Abbruch nur noch zwischen Bereichen in `RangeExecutor` und in den Euklid-Vorbereitungen.
- SearchHooks: Interne Einhängepunkte (`step`, `checkpoint`, `reserve`, `finish`, `countFilter`) für Add-ons aller Suchwege. `NoHooks` ergibt die Grundfunktion, `AddOns.RuntimeHooks` bündelt die Add-ons mit Laufzeitschaltern und setzt sich aus je einem Typ pro Add-on unter `Sources/Core/AddOns/` zusammen; je Suchweg zwei Spezialisierungen. Filter bleiben Suchvertrag, keine Hooks.
- AddOns.FilterCountingHooks: Einziger Hook-Typ mit auslesbarer Filterstatistik. Der Dekorator ergänzt die übrigen Hooks für Brute Force, Gauß und Euklid SidePairs, nur bei eingeschalteter Statistik (dritte Spezialisierung), weil schon eine Laufzeitprüfung je Kandidat die innerste Schleife verlangsamt.
- Filterzählergruppe (`EulerCore.FilterGroup`): Der Suchweg legt über `CountsFilterSteps` Reihenfolge, Bezeichnung, Rohwert, Bezugsgrößen und Fortschrittsanzeige der Zähler fest. `EulerCore.Path.filterGroups` liefert diese Daten für CLI und GUI. Ohne Filterstatistik ist die Liste leer.
- Filterstatistik (`EulerCore.FilterStatistics`): Beobachtete Arbeit eines Suchwegs je Batch; jeder Suchweg füllt seine Gruppe. Brute Force: Kandidaten, Paritäts- und Residuen-Ablehnungen, Quadratprüfungen, Treffer. Gauß: Skalierungen (davon unbrauchbar), Masken (davon verworfen), Partner, größere Gegenkatheten, Partner unter der Untergrenze, Paarprüfungen, Treffer. Euklid SidePairs zählt Paarprüfungen und Treffer. Brute Force SidePairs zählt zusätzlich zu den Flächentreffern die Paarprüfungen und Ziegel der Tabelle.
- Gesparte Paarprüfungen: Differenz zwischen allen Kombinationen der verbliebenen Partner und den tatsächlich geprüften Kombinationen nach Paritätsaufteilung. Übersprungene Kanten und Paare sowie wegen ggT > 1 verworfene Treffer zählen separat.
- Signposts: Add-on `signposts`; `RangeExecutor` markiert `prepare` und jeden Bereich als `OSSignposter`-Intervall der Kategorie „Points of Interest“ für Instruments.
- Bereichsausführung: `RangeExecutor` startet für `EulerCore.batches` begrenzt viele Worker und liefert fertige Bereiche.
- Direkte Suchwege (`Euclid.DirectSearch`, `BruteForce.DirectSearch`, `Gaussian.DirectSearch`): Prüfen ohne Seitenpaartabelle; Euklid direkt nutzt einen global vorbereiteten Tripelgraphen, Brute Force direkt ist die unabhängige Referenz. Die Bereichsverwaltung liegt außerhalb in `RangeExecutor`.
- EulerCore.Batch: Öffentliches Bereichsergebnis mit Ziegeln und optionaler Tripel-/Seitenpaaranzahl.
