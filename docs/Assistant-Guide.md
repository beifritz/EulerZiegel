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
- Verbindliche Namen siehe Glossar: EuclidTripletGenerator, EuclidParameters, MNIndexIterator, TriangularIndexExperimental.

## Doku‑Kanon

Wir pflegen bewusst wenige, stabile Dokumente (Single Source of Truth):
- Assistant‑Guide.md – Arbeitsweise, Regeln, Bench‑Pfad.
- Glossar.md – Kurzdefinitionen & verbindliche Namen (inkl. „Filter‑Vertrag“).
- ProjectNotes.md – Entscheidungen [VI] + kurze Begründungen, Review‑Termine.
- docs/Chat‑Protokolle/ – Tagesprotokolle mit „Notizen (CA)“ und „Review (CA)“.
- Verbindliche Namen siehe Glossar: EuclidTripletGenerator, EuclidParameters, MNIndexIterator, TriangularIndexExperimental.

## Doku‑Kanon

Wir pflegen bewusst wenige, stabile Dokumente (Single Source of Truth):
- Assistant‑Guide.md – Arbeitsweise, Regeln, Bench‑Pfad.
- Glossar.md – Kurzdefinitionen & verbindliche Namen (inkl. „Filter‑Vertrag“).
- ProjectNotes.md – Entscheidungen [VI] + kurze Begründungen, Review‑Termine.
- docs/Chat‑Protokolle/ – Tagesprotokolle mit „Notizen (CA)“ und „Review (CA)“.

Hinweis: Verweise statt Duplikate. Änderungen an Begriffen zuerst im Glossar.
