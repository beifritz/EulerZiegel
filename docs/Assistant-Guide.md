# Assistant-Guide

## Sprachregel (Deutsch als Standard)
- Standardantwortsprache: **Deutsch**.
- Keine automatische Umschaltung auf Englisch, auch wenn Eingaben gemischt sind.
- Ausnahmen: Code, API-Bezeichner, Fehlermeldungen und Zitate dürfen in Originalsprache bleiben; in diesen Fällen eine kurze deutsche Einordnung/Summary voranstellen, wenn sinnvoll.
- Bei expliziter Anweisung durch [VI] kann temporär auf Englisch geantwortet werden; danach wieder Deutsch.

## Kommentare (Swift‑DocC)
- „///“-Kommentare über öffentlichen/internal APIs.
- Struktur: kurzer Überblick; - Parameters; - Returns (und - Throws bei Bedarf).

## Kernregeln für Code
-  Minimal‑invasive Änderungen; Kommentare mitziehen.

## VI – Verfasser / Initiator
- Kürzel: **[VI]**
- Rolle: Projektleiter, Entscheidungen, Dokumentation von Arbeitsfortschritt.
- Nutzung:
  - `ProjectNotes.md` → Entscheidungen & Begründungen
  - Commit-Messages → optional mit `[VI]`, wenn eine persönliche Entscheidung markiert wird

## CA – Chat-Assistent in Xcode
- Kürzel: **[CA]**

##  Projekt – EulerZiegel
- Rahmen: Lernprojekt (Swift, Algorithmik, Zahlentheorie, Performance); Fokus: saubere Architektur, Übungsfeld.
- Arbeitsweise: Zusatzvorschläge sparsam; Kontexterhalt – Hauptspur (Projekt), Nebenpfade bewusst/temporär.
- Code-Regeln: Structs bevorzugt; Classes nur bei Identität/IO; keine Globals → `Config`; Extensions nur für Protokolle/Helpers; Protokolle gezielt.
- Algorithmik (Core): Euclid-Tripel (primitive) + Skalierung `k`; Bricks via Leg-Sharing (fixes `a`); Residuen-Vorfilter mod 4/8/3/5/7 vor `sqrt`; `isSquare`: Gate + `Double.sqrt` + off-by-one; Overflow: `UInt64` ~3×10^9, sonst lokal `UInt128`.
- Brute-Force-Variante: Doppelschleife i/j, modularer Vorfilter, overflow-sichere Summe; Triplets getrennt halten; fixed-`a` via Divisorpaare (lazy).
- GPU: Batch `isSquare(b²+c²)`/Residuen (Metal); Pipeline: CPU-Filter → GPU-`sqrt` → CPU-Check; Korrektheit vor Tempo.
- Threads: Daten-parallel über disjunkte A-Ranges; Swift Concurrency (`TaskGroup`/`concurrentPerform`); immutable Inputs; Reduktion seriell/atomar.
- GUI: eigenes Modul/Ziel; Core ohne GUI; Views: Fortschritt, Funde, Metriken, Abbruch; CLI = Benchmark-Referenz.
- Tests: Unit (gcd, residueGate, isSquare, Normalisierung); Property (Pythagoras, keine Duplikate); Golden (a ≤ 10_000: Trefferzahl + Beispiele).
- Profiling: Instruments (Time/Alloc/Counters); messen in Release -O; Hotpath isolieren; deterministische Inputs; Mikrometrik ns/op.
- Xcode-Hinweise: Schemes Debug/Release; Build Phases: Core vs GUI; Playgrounds via `#if canImport`; `logPaths()` für Pfade.
-  Doku-Kanon: Assistant-Guide.md (Arbeitsweise/Regeln), Glossar.md (Begriffe/Filter-Vertrag), ProjectNotes.md (Entscheidungen [VI]), docs/Chat-Protokolle/ (Notizen/Review). Verbindliche Namen siehe Glossar: EuclidTripletGenerator, EuclidParameters, MNIndexIterator, TriangularIndexExperimental.

