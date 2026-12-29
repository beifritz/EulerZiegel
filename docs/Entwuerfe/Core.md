# Core sichten [VI]

Befundliste für M21, Stand 28.12.2026 (Core 0.22.0, App 0.44.0). Befunde und Empfehlungen
sind Vorschläge [CA]; [VI] entscheidet je Zeile in der letzten Spalte.

**Ziel**

Klar entschieden, was im Core bleibt, wegfällt oder in einen anderen Bereich gehört. Der Core
enthält danach nur Suche, Suchvertrag und Laufsteuerung; Aufgaben der Ablage liegen in Storage.
Suchverfahren und Ergebnisse ändern sich nicht.

**Umfang**

- Grundlage: Code (`Sources/Core`, rund 4.000 Zeilen in 28 Dateien) und Aufrufer per Suche
  über `Sources/` und `Tests/`.
- Befund: **behalten**, **raus** (entfernen oder ins Testtarget) oder **verschieben** (in einen
  anderen Bereich). Verschiebungen und entfallende Typen sind Strukturänderungen und brauchen
  die Entscheidung [VI].
- Maßstab: [Prinzipien](../Prinzipien.md), Architektur in [AGENTS.md](../../AGENTS.md#projekt--eulerziegel)
  und das Zielbild („Der Core bleibt von der Ablage unabhängig“).

## Typen und Dateien

| # | Ort | Typ oder Teil | Aufrufer | Befund und Empfehlung [CA] | Prinzip | Entscheidung [VI] |
| --- | --- | --- | --- | --- | --- | --- |
| K1 | API/Coverage.swift | `EulerCore.Coverage`, `Configuration.remaining(after:)` | Storage, GUI (Datenbank), Tests | **Verschieben** nach Storage: abgelegte Bereiche einer Datenbank sind Ablagewissen. `remaining(after:)` braucht nur den öffentlichen Initializer von `Configuration` und `missing(in:)`, das mitwandert. | Core unabhängig von der Ablage | Wie empfohlen. |
| K2 | API/Coverage.swift | `EulerCore.StoreError` | Storage, Tests | **Verschieben** nach Storage: Fehler der Ablage samt Texten („Datenbank widersprüchlich …“). Danach wirft `Coverage` den Storage-Fehler. | Core unabhängig von der Ablage | Wie empfohlen. |
| K3 | API/Coverage.swift | `EulerCore.Check` | Storage, CLI, GUI (Prüfung), Tests | **Verschieben** nach Storage: Vergleich von Bestand und Prüfer gehört zum Prüfablauf, den Storage für CLI und GUI führt. | Core unabhängig von der Ablage | Wie empfohlen. |
| K4 | API/Coverage.swift | `Contract.series` | Storage, Tests | **Verschieben** nach Storage: Kennung der Ergebnisreihe mit Text „ab“; der Suchvertrag selbst bleibt im Core. | Core unabhängig von der Ablage | Wie empfohlen. |
| K5 | API/Contract.swift | `Contract`, `EulerCore.version`, `gitRevision` | Storage, CLI, GUI | Behalten: Suchvertrag und Herkunft des Core gehören zum Core. | – | Wie empfohlen. |
| K6 | API/Batch.swift | `Progress.Snapshot.longestRange` | niemand | **Raus**: wird gesetzt, aber nirgends gelesen. | Aufräumen gehört zur Aufgabe | Wie empfohlen. |
| K7 | API/Batch.swift | `Progress.PackageTimes.lastSeconds` | niemand | **Raus**: wird geschrieben, aber nirgends gelesen. | Aufräumen gehört zur Aufgabe | Wie empfohlen. |
| K8 | API/Batch.swift | `Progress` (übrige Felder), `Batch`, `FilterStatistics` | CLI, GUI, Configuration | Behalten. Die Bezeichnungen der Zähler stehen in `FilterGroup` (K11). | – | Wie empfohlen. |
| K9 | API/Brick.swift | `Brick.multiples(upTo:)` | nur Tests (5), Doku „als Hilfe“ | **Raus** ins Testtarget; `CoreSchnittstelle.md` anpassen. Später andocken: bei der Ableitung skalierter Ziegel (C, Storage). | Testhilfen im Testtarget | Wie empfohlen. |
| K10 | API/EulerCore.swift | `EulerCore.batches` | Tests (19), Vorschau `CoreActivityView`, Doku | Behalten: dokumentierter einfacher Einstieg ohne Pause; `forEachBatch` baut auf demselben Start auf, kein doppelter Code. | – | Wie empfohlen. |
| K11 | API/FilterGroup.swift | `FilterGroup`, `Counter` | Configuration (Filterstatistik) | Behalten; Bezeichnungen lokalisieren (K21). | – | Wie empfohlen. |
| K12 | API/EulerCore.swift | `forEachBatch`, `RunControl`, `Error`, `AddOns` | CLI, GUI, Storage, Configuration | Behalten; Fehlertexte lokalisieren, „Bereichsgröße“ → „Paketgröße“ (K22). | – | Wie empfohlen. |
| K13 | API/Configuration.swift | `Configuration`, `Algorithm`, `Mode`, `Priority`, `WorkRanges` | alle | Behalten. `Algorithm.title` und `Mode.title` sind Suchweg-Wissen im Core (Entscheidung [VI]); lokalisieren. | Suchweg-Wissen im Suchweg-Typ | Behalten (Weg A). |
| K14 | API/Path.swift | `Path`, `AddOn`, `OptionAxis`, `Options` | CLI, GUI, Configuration | Behalten; Zusammenfassung, Phasen und Achsentexte lokalisieren. | Daten an der Grenze | Wie empfohlen. |
| K15 | Search/ | `SearchPath` mit Fähigkeiten, `SearchPaths`, `SearchDispatcher`, `RangeExecutor`, `SearchHooks`, `SidePairTable` | Core | Behalten: Aufbau wie in AGENTS.md beschrieben; keine fremden Aufgaben. | Protokolle intern, `…Work`-Muster | Wie empfohlen. |
| K16 | AddOns/ | `RuntimeHooks` mit je einem Typ pro Add-on, `FilterCountingHooks`, `Progress` | Core | Behalten: ein Typ je Add-on ist entschieden; die Reservierung spart messbar rund 2 % ([Add-ons](../Experimente/Addons/README.md)). | – | Wie empfohlen. |
| K17 | Algorithms/BruteForce | `firstPartner(of:minimum:)`, `countLowerBoundSkips` als freie Funktionen | Brute Force, Tests (5) | **Einordnen** in den Namensraum `BruteForce` wie die übrigen Filtertypen; reine Umbenennung, Ergebnis unverändert. | Struktur folgt Fachlichkeit | Wie empfohlen. |
| K18 | Algorithms/ | Euklid, Brute Force, Gauß mit Suchwegen, Strategien und `GaussInt` | Core | Behalten. | – | Wie empfohlen. |
| K19 | Math/CoreGlobal.swift | `CoreGlobal` mit einer Konstante `maximumEdge` | `EulerCore.maximumEdge`, Tests (2) | **Raus**: Namensraum mit einem Wert; Konstante und Zahlenvertrag (Kommentar) direkt an `EulerCore.maximumEdge`, Tests nutzen diese. | Keine leeren Wrapper | Wie empfohlen. |
| K20 | Math/ | `Side`, `LegPair`, `SegmentedFactorSieve`, `MathHelpers`, `MathTypes` | Core | Behalten. | – | Wie empfohlen. |

## Quer durch den Core

| # | Thema | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| K21 | Lokalisierung | Rund 60 sichtbare Texte in 17 Dateien: Fehler, Titel von Verfahren und Ausführungsart, Zusammenfassungen und Phasen der Suchwege, Optionsachsen, Filterzähler. String Catalog im Framework, Texte mit `bundle: #bundle`. Ausgenommen: `preconditionFailure`-Texte. Die Texte aus K2 wandern mit nach Storage. | Wie empfohlen. |
| K22 | Glossar | „Bereichsgröße“ an 8 Stellen (Meldung `invalidParallelConfiguration`, Kommentare) → „Paketgröße“. | Wie empfohlen. |
| K23 | Übrige C-Einträge `Core` | Prioritätsanhebung bei `worker.value` und Laufzeitniveau Euklid SidePairs sind Messaufgaben, keine Sichtung; in C belassen. | Wie empfohlen. |
