# Configuration sichten [VI]

Befundliste für M23, Stand 28.12.2026 (App 0.46.0). Befunde und Empfehlungen sind
Vorschläge [CA]; [VI] entscheidet je Zeile in der letzten Spalte.

**Ziel**

Klar entschieden, was in `Sources/Configuration` bleibt, wegfällt oder anders geordnet wird.
Configuration enthält danach nur Profilformat und Darstellungshilfen für CLI und GUI, ohne SQL
und ohne Aufgaben von Storage oder den Oberflächen. Ausrichtung wie bei M22: Ein fremder Leser
auf GitHub versteht Aufbau und Namen. Ergebnisse ändern sich nicht.

**Umfang**

- Grundlage: Code (`Sources/Configuration`, rund 1.050 Zeilen in 10 Dateien, davon
  `RunProfile.swift` mit 456) und Aufrufer per Suche über `Sources/` und `Tests/`.
- Zielstruktur geprüft: Configuration kennt Storage nicht und umgekehrt; kein SQL.
- Private Angaben: keine. Die Bundle-Kennung `de.beifritz.EulerZiegel` in
  `docs/Profilformat.md` ist nach dem [Entwurf GitHub](GitHub.md) (Frage 4) öffentlich.
- Profile mit dem früheren Feld `run.minEdge`: keine in `Profiles/`, `docs/Experimente/`,
  `misc/` und `~/Documents`.

## Typen und Dateien

| # | Ort | Typ oder Teil | Aufrufer | Befund und Empfehlung [CA] | Prinzip | Entscheidung [VI] |
| --- | --- | --- | --- | --- | --- | --- |
| C1 | RunProfile.swift | Lesen von `run.minEdge` aus früheren Profilen | nur ein Test | **Raus**: Kein Profil nutzt das Feld noch. Danach meldet ein solches Profil wie jedes unbekannte Feld „Unbekanntes Feld in 'run': minEdge; erlaubt: …“. `docs/Profilformat.md` und den Test anpassen. | Aufräumen gehört zur Aufgabe || Wie empfohlen. |
| C2 | RunProfile.swift | `RunProfile.init(name:note:ranges:algorithm:mode:workers:rangeSize:options:addOns:)` | nur Tests (8) | **Raus** ins Testtarget als `extension RunProfile` in `ProfileTests.swift`; produktiv entstehen Profile aus JSON oder aus `RunProfile()`. | Testhilfen im Testtarget || Wie empfohlen. |
| C3 | RunProfile.swift, PackageTuning.swift | Automatik für Worker und Paketgröße verteilt: `Run.batchCount`, `Run.tune`, `Run.suggestParallelism` in `RunProfile.swift`, `RunProfile.suggestParallelism` und die Regeln in `PackageTuning.swift` | CLI (`--tune`), GUI (Automatik), Tests | **Zusammenlegen** in `PackageTuning.swift`: Die drei Methoden von `RunProfile.Run` ziehen dorthin um. `RunProfile.swift` enthält dann nur das Profilformat. Inhalt unverändert. | Struktur folgt Fachlichkeit || Wie empfohlen. |
| C4 | TimeBudget.swift | `TimeBudget.Format`, `TimeBudget.wait` | CLI, GUI (je 2) | Behalten: Das Zeitbudget ist ein Profilfeld (`run.timeLimit`); `wait` ist klein und gehört zu Format und Feld. Die Abläufe in Storage kennen kein Zeitbudget. | – || Wie empfohlen. |
| C5 | CapabilityText.swift | `pathName`, `axes`, `selectedOptions`, `changedOptions`, `ineffective…`, `paths(supporting:)` | CLI, GUI | Behalten. `pathName` bildet dieselbe Kennung wie `EulerCore.Path.id`, braucht aber keinen gültigen Suchweg. Der Optionstext mit „, “ steht hier und in `RunsListView` (zwei Stellen, Dreierregel nicht erreicht). | Dreierregel || Wie empfohlen. |
| C6 | AddOnCatalog.swift | `AddOnDescriptor`, `AddOnCatalog` | CLI, GUI, Tests | Behalten: beschreibende Tabelle für CLI, GUI und JSON nach AGENTS.md. | Daten an der Grenze || Wie empfohlen. |
| C7 | FilterStatisticsText.swift | Text, Zeilen, Kombinationsanteil | CLI, GUI, Tests | Behalten; der Kombinationsanteil wird in der GUI weiter angezeigt. | – || Wie empfohlen. |
| C8 | RunProfileStore.swift, RunAnalysis.swift, RunDurationFormat.swift, PriorityText.swift | Laden und Speichern, Laufbeobachtung, Dauerformat, Prioritätstexte | CLI, GUI, Tests | Behalten. `Priority.title` steht anders als `Algorithm.title` (K13) hier, weil die Priorität kein Suchweg-Wissen ist. | – || Wie empfohlen. |

## Tests

| # | Thema | Befund und Empfehlung [CA] | Entscheidung [VI] |
| --- | --- | --- | --- |
| T1 | Betroffene Tests | C1 ändert den Test „minEdge gehört zum Suchblock …“ in `ProfileTests.swift`: Das frühere Feld wird abgelehnt statt übernommen. C2 verschiebt die Testhilfe. Mitziehen. || Wie empfohlen. |
| T2 | Configuration-Tests insgesamt | `ProfileTests` (751 Zeilen, 43 Tests), `PriorityTests`, `EdgeRangeEditorTests`, `SelectionTests`, Teile von `AlgorithmSelectionTests` und `ScanLifecycleTests`. Doppelungen sichtet M25 für die ganze Suite. || Wie empfohlen. |
