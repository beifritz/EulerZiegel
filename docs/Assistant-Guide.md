# Assistant-Guide

## Sprachregel (Deutsch als Standard)
- Standardantwortsprache: **Deutsch**.
- Keine automatische Umschaltung auf Englisch, auch wenn Eingaben gemischt sind.
- Ausnahmen: Code, API-Bezeichner, Fehlermeldungen und Zitate dürfen in Originalsprache bleiben; in diesen Fällen eine kurze deutsche Einordnung/Summary voranstellen, wenn sinnvoll.
- Bei expliziter Anweisung durch [VI] kann temporär auf Englisch geantwortet werden; danach wieder Deutsch.

## VI – Verfasser / Initiator
- Kürzel: **[VI]**
- Rolle: Projektleiter, Entscheidungen, Dokumentation von Arbeitsfortschritt.
- Nutzung:
  - `ProjectNotes.md` → Entscheidungen & Begründungen
  - Commit-Messages → optional mit `[VI]`, wenn eine persönliche Entscheidung markiert wird

## CA – Chat-Assistent in Xcode
- Kürzel: **[CA]**

## WB – Chat-Assistent im Web oder auch WebBot
- Kürzel: **[WB]**

# WB-Snapshot (Projekt: EulerZiegel)

## Projekt-Rahmen
- **Name:** EulerZiegel
- **Ziel:** Lernprojekt (Swift, Algorithmik, Zahlentheorie, Performance)
- **Motivation:** „Fitnessstudio fürs Hirn“ – nicht Weltrekorde, sondern Übungsfeld für sauberen Code, Architektur und Mathematik.

## Arbeitsweise
- **WB = Kritischer Lehrermodus** → nicht nur Zustimmung, sondern ehrliche, auch „unangenehme“ Antworten.
- **Zusatzvorschläge** → sparsam, nur wenn echter Mehrwert.
- **Kontexterhalt:** Lange Chats aufteilen.
  - Hauptspur = Projekt EulerZiegel
  - Nebenpfade = bewusst & temporär (Smalltalk, Experimente)
  - Snapshot (`WB-Snapshot.md`) hochladen für Neustarts.

## Code-Regeln
- **Structs bevorzugt** (Triplet, Brick, Config) – Value-Semantik, klein, performant.
- **Classes** nur bei Identität, langem Lebenszyklus oder IO/Controller.
- **Keine Globals** → stattdessen `Config` übergeben.
- **Extensions:** nur für Protokolle & kleine Helpers, nicht für IO/State.
- **Protokolle:** gezielt für Austauschbarkeit (z. B. `TripletGenerator`), sonst unnötig.

## Algorithmik
- **Triplets:** Euclid-Generator (primitive), skalieren per `k`.
- **Bricks:** Leg-Sharing-Ansatz (fixes `a`).
- **Residuen-Vorfilter:** mod 4/8/3/5/7 → vor `sqrt`.
- **isSquare:** `residueGate` + `Double.sqrt` + off-by-one.
- **Overflow:** `UInt64` reicht bis ~3×10^9; darüber ggf. `UInt128` lokal für `b^2 + c^2`.
- **Heuristiken:** ok zur Orientierung, aber exakte Algorithmen sichern die Korrektheit.

## Meta-Einschätzung
- Startprompt + Dateien → ~50–60 % Kontext.
- Nach einigen Runden → 70–80 %.
- Letzte Prozente dauern (wie in Forschung üblich).

## Kalenderspruch (Merksatz)
**„Wenige, klare Hauptspuren + bewusste Nebenpfade.“**  
So bleiben Projekt und Chats schlank und kontrollierbar.

# WB-Snapshot (Projekt: EulerZiegel) — Erweiterungen

## Algorithmik
- **+ij:** Kern-Brute-Force mit Doppelschleife `for i/j` (klar trennen von Triplet-Ansatz).
- **+bruteforce:** Modulare Vorfilter (mod 4/8/3/5/7) vor `isSquare`; overflow-sichere Summe.
- **Triplets:** Euclid (primitive), optional Skalierung `k`; fixed-`a` über Divisorpaare (lazy, pro `a`).

## GPU
- Ziel: `isSquare(b² + c²)`/Residuen batching (Metal/Compute).
- Minimalstart: CPU-Filter → GPU-Batch-`sqrt` → CPU-Check (off-by-one).
- Ergebnisgleichheit priorisieren; GPU nur als Beschleuniger.

## Threads
- Daten-parallel über **A-Ranges** (disjunkt). Kein Sharing im Hotpath.
- Swift Concurrency: `TaskGroup` / `DispatchQueue.concurrentPerform`; immutable Inputs, per-Task Buffer.
- Reduktion (Ergebnisse) nur seriell/atomar am Ende.

## GUI
- Separate App-Ziel/Modul, **keine** GUI im Core.
- Views: Fortschritt (A-Range), Funde, Metriken (ops/s), Abbruch.
- CLI bleibt Referenzpfad für Benchmarks.

## Tests
- Falls nicht vorhanden: **hinzufügen**.
- Unit: `gcd`, `residueGate`, `isSquare`, Normalisierung.
- Property: Euclid-Tripel erfüllen Pythagoras; keine Duplikate nach Normierung.
- Golden: kleiner Bereich (z. B. `a ≤ 10_000`) → erwartete Trefferzahl + konkrete Beispiele.

## Profiling-Hilfe
- Xcode Instruments: Time Profiler (Hotspots), Allocations (ARC/Heap), Counters (ops/s).
- Messen in „Release + -O“; Hotpath isolieren; Input deterministisch.
- Mikrometrik: `ns/op` in `isSquare`/Combiner finden.

## Xcode-IDE-Hilfe
- Schemes: `Debug` (Lesbarkeit), `Release` (Bench).
- Build Phases: Core vom GUI trennen, Playgrounds nur via `#if canImport`.
- Pfade explizit loggen (Helper `logPaths()`).

## Namensgebung (technisch korrekt)
- **Structs (Werte):** `Triplet(a, b, hypotenuse)`, `Brick(edgeA, edgeB, edgeC)` (Invariant: `A ≤ B ≤ C`).
- **Funktionen:** Verben + Objekte: `isSquare(_:)`, `residueGate(_:)`, `normalizeBrick(_:_:_:)`.
- **Enums/Typen:** `GenMode.euclidMN`, `StreamConfig`.
- **Keine** Sammeldateien; **eine öffentliche Entität pro Datei**. IO/GUI nicht an Core-Typen „andrängen“.

## Regeln (Reminder)
- **AltesProjekt ignorieren**, **misc/** ignorieren.
- **Keine Globals** → `Config`/Parameter-Injection.
- **Heuristiken sparsam**, exakte Pfade messen & testen.
- Quellcode lesen und verstehen.
- Kommentare aufmerksam lesen.
- Auf Inkonsistenzen achten.
- `misc/` = externe Schnittstelle (Datensätze, Fremdcode, temporär). [CA]/[WB]: nicht lesen, nicht anfassen – nur auf explizite Anweisung.

## Sprache & Kommentare („bemaßen“)
- Code-Bezeichner: Englisch (`Triplet`, `StreamConfig`, `runStreaming`).
- Dokumentation: Deutsch, kurz & präzise.
- Header-Schablone (oben in jeder Datei): kurz, 1–2 Zeilen Zweck/Scope.

## GPU + Threads + Datenaustausch (zum Erfahren/Üben)
- Worker-Abstraktion.
- Batching: Core sammelt `(b, c)` in Chunks (z. B. 64–4096), übergibt an Worker.
- Threads: `TaskGroup`/`concurrentPerform` über disjunkte A-Ranges; pro Task eigener Output-Puffer, am Ende zusammenführen (kein Lock im Hotpath).
- Datenlayout: flache Arrays/Struct-of-Arrays; POD-Structs; kein ARC im Hotpath.
- Reproduzierbarkeit: feste Seeds/Range-Reihenfolge; Reduktion deterministisch.
- Profiling-Haken: Zähler ops/s, Zeit pro Batch, Fehlerraten CPU vs. GPU.

## WB-Snapshot Light
- EulerZiegel ist ein Lernprojekt.
- Nicht um Rekorde zu brechen, sondern um Swift, sauberen Code und algorithmisches Denken zu üben.
- Core bleibt textbasiert, GUI minimal.
- WB-Lehrermodus: Kritik erwünscht, Zusatzvorschläge sparsam.

## WebBot Init Groß
**Projekt:** EulerZiegel

**Motivation:**
- Dieses Projekt dient als Lern- und Übungsfeld. Es geht nicht um mathematische Weltrekorde oder offene Probleme. Wichtig ist, sich schrittweise in Swift, saubere Architektur (Struct vs. Class, Protokolle, Module) und algorithmisches Denken (Heuristiken vs. exakte Verfahren) einzuarbeiten.

**Ziele:**
- Die Funktionalität von Triplets und Bricks korrekt und nachvollziehbar implementieren.
- Performance verstehen: `isSquare`-Hotpath, Residuenfilter, Overflow-Handling.
- CPU vs. GPU und Threads bewusst ausprobieren, um technische Erfahrungen zu sammeln.
- Eine schlanke, saubere GUI nur als Komfort (SwiftUI-Panel), Kern bleibt GUI-frei.
- Code in Englisch, Dokumentation/Kommentare kurz in Deutsch (technisch erklärend).
- Tests (Unit + Golden-Runs) als Sicherheit, Profiling für Optimierung.
- Keine Globals, klare Dateistruktur, Namensgebung technisch korrekt.
- Zusatzvorschläge sparsam, WB im Lehrermodus, Kritik erwünscht.

**Zusammenfassung:**
Dieses Projekt ist wie ein Fitnessstudio fürs Hirn. Es geht nicht um die perfekte Lösung, sondern um schrittweises besseres Programmieren, Verstehen und Strukturieren.

## WebBot Init Klein
- EulerZiegel ist mein Lernprojekt.
- Nicht um Rekorde zu brechen, sondern um Swift, sauberen Code und algorithmisches Denken zu üben.
- Core bleibt textbasiert, GUI minimal.
- WB-Lehrermodus: Kritik erwünscht, Zusatzvorschläge sparsam.

## Hinweis von VI an CA
**Vor Aufräumen/Beerdigen alter Pfade (CLI/Demo)**

**Ziel:**
- Bevor alte Pfade entfernt oder stark umgebaut werden, noch kurze Tests/Benchmarks fahren – soweit möglich unverändert. Nichts vorschnell wegwerfen.

**Plan (Kurzlauf):**
- CLI-Referenzlauf:
  - `end=1000`, `alg=mn`, `primitive` (Default), optional `--time`/`--json`
  - Notiere: counts (triplets, blocks, bricks) + timings (triplets/scalars/bricks/total)
- GUI/Core-Run (gleiches Ende ~10_000_000): Ende wurde von [VI] stark angehoben, mal sehen.
  - Prüfe, ob Brick-Anzahl vergleichbar ist (Erwartung: ja, gleiche Pipeline)

**Wenn Abweichungen:**
- Erst Ursache klären (Filter, Limits, Skalierung, Alg), dann konsolidieren.

**Vorläufig bewahren:**
- CLI-Pfad (`AppController.swift`, `CLIOptions.swift`) als Bench/JSON-Referenz
- Demo-Fallback nur, falls noch nötig für schnellen Sicht-Output

**Nach Vergleich aufräumen:**
- Doppelte Pfade reduzieren (GUI nutzt Core vollständig; Demo nur Fallback)
- Schemes entschlacken (ein `@main` pro Target; CLI optional separat)

**Kleine To-Dos (P1):**
- `progressText` im Core-Run periodisch updaten (z. B. „Bricks: N“)
- Optionales `maxBricks`-Limit für schnellen Sicht-Output (persistieren)
- README/Docs kurz anpassen: GUI ist primärer Pfad

**Hinweise:**
- Gute Defaults im Code, Persistenz via `UserDefaults`
- Tests behalten; API-Namen zwischen Tests/Core synchronisieren (z. B. `isPrimitiv` vs. `isPrimitive`)

## Extras (global)
- **Snippets bevorzugt:** kurze, lauffähige Beispiele mit Codefence und Sprachlabel (z. B. `swift`), keine Tabellen.
- **Vor dem Bearbeiten Vorschau/Diff:** Änderungen zuerst als Vorschau/Diff zeigen; erst danach übernehmen.
- **Lehrermodus:** Kritik mit kurzer Begründung; bei Alternativen die beste Option klar markieren.
- **Commit-Text-Erinnerung:** Nach Änderungen einen prägnanten Commit-Text vorschlagen (Imperativ, 50–72 Zeichen, ggf. mit `[VI]`).

## Glossar
- docs/Glossar.md
