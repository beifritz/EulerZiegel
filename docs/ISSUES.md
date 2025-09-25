# Projekt-Issues (kurz)

Hinweis: Die priorisierte Liste wurde nach docs/ISSUES.md verschoben und dort gepflegt.

## Prioritäten (Leitfaden)

- P0: Sehr wichtig / Blocker – zuerst erledigen; notwendig für den nächsten Meilenstein.
- P1: Wichtig – zeitnah einplanen; erhöht Nutzen/Tempo spürbar.
- P2: Nützlich – nach P0/P1; verbessert Qualität/Ergonomie.
- P3: Nice-to-have – optional; nur wenn Kapazität frei ist.
- P?: Noch nicht priorisiert – muss in P0–P3 einsortiert werden.

Hinweis: Wenn eine Aufgabe unklar ist, zunächst als P? eintragen und im nächsten Planning einsortieren.

## Erledigt

- [x] CLI/GUI getrennt (keine `CLI_APP`-Umschaltung mehr)
- [x] Argumente mit ArgumentParser (`CLIOptions.swift`), `AppController-CLI.swift` nutzt `Config`
- [x] CLI Entry via `EulerZiegel/CLI/EulerZiegelCLI.swift` (@main), `main.swift` neutral

## Offen (v0.1)

### Nächste Schritte (vereinbart)

- [ ] [P0] Pfad-Referenzen aktualisieren: "mixes/VomWebBot" → "mixes/WB-OpenAI".
  - [X] ProjectNotes.md: Verweis aktualisiert
  - [X] Decision Log-Eintrag hinzugefügt (2025-09-25)
  - [X] Repo-Suchlauf nach "VomWebBot" (weitere Stellen prüfen)
  - [ ] Assistant-Guide anpassen: mixes/ Unterordner-Konventionen (WB-OpenAI, WB-Claude) und BOT-SCOPE/Skiplist
- [ ] [P0] Alte README-Varianten final entfernen/migrieren; Commit + Push durchführen (Root-README bleibt, Detailinhalte nach ./docs/; Links prüfen).
  - [X] Inhalte aus alten READMEs nach ./docs/ verschoben
  - [X] Links/Verweise in README.md auf ./docs/ aktualisiert
  - [X] Verwaiste/alte README-Dateien entfernt
  - [X] Build/Tests lokal erfolgreich
  - [X] Commit & Push durchgeführt
- [ ] Validierung bis 10.000 dokumentieren (README): Laufzeit, Count, kurze Beispielausgabe
- [ ] Kleines deterministisches E2E-Beispiel (Limit wählen, erwartete Anzahl, Test)
- [ ] Verbose-Logging granularisieren (`--vv`), optional Ausgabe in Datei
- [ ] README konsolidieren: Root-README als kanonische Quelle belassen; Inhalte aus README-docs.md und README-swift-argument-parser.md in ./docs/ überführen.
- [ ] In ./README.md Abschnitt „Dokumentation“ ergänzen und auf ./docs/Assistant-Guide.md sowie ./docs/Swift-Argument-Parser.md verlinken.

- [ ] [P0] mixes: Nächster Schritt gemäß Slot-Ende (2025-09-25) vorbereiten/prüfen.

- [ ] [P1] Concurrency-Leitlinie/MainActor: Regeln festlegen und Hotspots prüfen.
  Akzeptanzkriterien:
  - [ ] Kurzer Leitfaden in docs/Assistant-Guide.md (wann @MainActor, wann Hintergrund)
  - [ ] Mind. 2 Stellen im Code identifiziert/markiert, an denen UI-State nur am MainActor geändert wird
  - [ ] Beispielcode/Snippet für `MainActor.run {}` und `@MainActor class/func`

- [ ] [P1] Algorithmusvergleich: `mixes/AltesProjekt/` vs. Tripel/Heuristik (aktueller Vorschlag).
  Akzeptanzkriterien:
  - [ ] Altes Projekt unter `mixes/AltesProjekt/` referenziert (keine Migration nötig)
  - [ ] Gemeinsamer Benchmark-Case (z. B. Limit=10_000) definiert
  - [ ] Laufzeit/Ergebnisvergleich dokumentiert (kurzer Absatz in BENCHMARKS.md oder README)
  - [ ] Erkenntnisse: Wo skaliert was besser? Nächste Optimierungsschritte notiert

- [ ] [P2] Research-Notiz „Perfect Cuboid“ (perfekter Ziegel) anlegen.
  Akzeptanzkriterien:
  - [ ] Kurze Zusammenfassung des Forschungsstands (offen/nicht bewiesen)
  - [ ] 2–3 Referenzen (Literatur/OEIS/Artikel) verlinkt
  - [ ] Hinweis: Fokus der App bleibt auf Euler bricks; perfect cuboid als Hintergrund

- [ ] [P2] Quake Fast Inverse Square Root evaluieren.
  Akzeptanzkriterien:
  - [ ] Vergleich `1/sqrt(x)` vs. `simd`/`Accelerate` vs. Quake-Trick auf Float-Daten
  - [ ] Messung auf aktuellem Mac (Release-Build), kurze Zahlenreihe
  - [ ] Fazit: Empfehlung für das Projekt (voraussichtlich Standard/Accelerate bevorzugen)

- [ ] [P1] GitHub-Meilensteine v0.1–v0.4 gemäß docs/MILESTONES.md anlegen.
  - [ ] v0.1: CLI-MVP (Brute-Force bis 10.000) – Beschreibung gemäß ./docs/MILESTONES.md
  - [ ] v0.2: Optimierte Methode (primitive Tripel, Benchmarks) – Beschreibung gemäß ./docs/MILESTONES.md
  - [ ] v0.3: GUI-Basis (SwiftUI) – Beschreibung gemäß ./docs/MILESTONES.md
  - [ ] v0.4: Skalierung/Performance – Beschreibung gemäß ./docs/MILESTONES.md
  - [ ] Labels prüfen/ergänzen (type, priority, area)
  - [ ] Relevante Issues den Meilensteinen zuordnen

- [ ] [P1] Issue „CLI-MVP: Brute-Force bis 10.000“ erstellen (Milestone v0.1).
  Akzeptanzkriterien:
  - [ ] CLI-Flag für Obergrenze (z. B. `--limit 10000`), Standardwert sinnvoll gesetzt
  - [ ] Ausgabe enthält mindestens: Anzahl gefundener Elemente und eine kleine Beispielausgabe
  - [ ] Lauf ist deterministisch reproduzierbar (gleiche Eingaben → gleiche Ausgabe)
  - [ ] Kurze Doku in README (Schnellstart) und ggf. BENCHMARKS.md (Zeit, Umgebung)
  - [ ] Minimaler Test (deterministische Erwartung für kleine Grenze, z. B. 200)

- [ ] [P1] Issue „Primitive Tripel: m–n/i–j-Generator“ erstellen (Milestone v0.2).
  Akzeptanzkriterien:
  - [ ] Generator erzeugt primitive Tripel (ggT(m,n)=1, unterschiedliche Parität; Duplikate ausgeschlossen)
  - [ ] Skalierung von primitiven Tripeln zu nicht-primitiven ist möglich (API oder Hilfsfunktion)
  - [ ] Validierung gegen kleinen Zahlenbereich (z. B. bis 500) mit bekannter Referenzmenge
  - [ ] Öffentliche API dokumentiert (Kurzkommentar, Beispiel)
  - [ ] Vergleich/Abgleich mit Brute-Force-Resultaten für einen kleinen Bereich
  - [ ] Alternativ: Cross-Check gegen externe Referenzen (Literatur/OEIS) für denselben Bereich

- [ ] [P1] Issue „Benchmark: Array vs. Set Lookup“ erstellen (Milestone v0.2).
  Akzeptanzkriterien:
  - [ ] Kleiner Benchmark-Harness (ContinuousClock) für Membership-Checks (N, k Durchläufe)
  - [ ] Vergleich: `Array.contains` vs. `Set.contains` bei gleicher Datenbasis
  - [ ] Ausgabe inkl. Umgebung (Build-Konfiguration, Gerät/CPU), Messparameter und Mittelwerte
  - [ ] Kurze Zusammenfassung in BENCHMARKS.md mit Empfehlung (wann Set/Array)
  - [ ] Optional: Skalierungsversuch (z. B. N=1e4, 1e5) sofern praktikabel

## Offen (Backlog, P?)

Hinweis: Diese Aufgaben sind noch nicht priorisiert. Bitte im Planning in P0–P3 überführen.

- [ ] [P2] Benchmark-Ausgabe: Build-Konfiguration (Release/Debug) kenntlich machen.
- [ ] [P1] MILESTONES prüfen/ergänzen; klaren Plan bestätigen (hohe Priorität).
- [ ] [P1] Unit-Tests hinzufügen (zunächst 2–3) mit Swift Testing; vorhandene Tests („EulerZiegelTests“, „EulerZiegelUITests“) berücksichtigen.
- [ ] [P3] Konzept „Scalare“ evaluieren: Eignung als Basistyp/Vererbung für „Triplet“ und „Bricks“ prüfen.
- [ ] [P2] GCD-Einsatz (Grand Central Dispatch) optimal integrieren.
- [ ] [P2] Extensions strukturieren und konsolidieren.
- [ ] [P2] Mechanismus für globale Einstellungen definieren und integrieren.
- [ ] [P2] Allgemeine Xcode-Projekteinstellungen prüfen und setzen.
- [ ] [P3] Source Control: Commit-Messages automatisiert erzeugen lassen bzw. temporär durch KI-Datei befüllen.
- [ ] [P2] Datei „Block“ auf Notwendigkeit prüfen; voraussichtlich entfernbar.
- [ ] [P2] Datenhaltung und Performance klären (RAM-Verbrauch, CPU-Last).
- [ ] [P1] Git-Push-Probleme analysieren und beheben (Synology-Serverrechte/Admin/User oder GitShell-Einschränkungen).
- [ ] [P2] Zweck und Notwendigkeit von „EulerZiegel.swift“ überprüfen.
- [ ] [P2] Einsatzbereich von „Blocks“ präzisieren (nur für Brick-Ermittlung? Keine große Datenstruktur für alle Dreiecke nötig).
- [ ] [P2] GUI-Strategie festlegen: reine Code-Erstellung vs. Interface Builder.
- [ ] [P2] Zwischenspeicherung berechneter Werte implementieren (UserDefaults oder Core Data).
- [ ] [P2] Workload-Verteilung über Threads/Queues verbessern.
- [ ] [P3] Langläufer-Architektur entwerfen (Programm unbegrenzt lauffähig; Grenzen durch Bricks-Anzahl). Umfassende Überarbeitung erforderlich.
- [ ] [P3] Lokalisierung für Deutsch und Englisch implementieren.
- [ ] [P3] App-Icons erstellen.
- [ ] [P2] Konsistente Namenskonventionen für Ordner, Dateien, Typen und Variablen festlegen und anwenden.
- [ ] [P3] C-Quelltexte (Quake-Engine) auf Verwendbarkeit prüfen.
- [ ] [P3] Programmversion in Xcode-Einstellungen oder als plist persistent speichern.
- [ ] [P2] Profiling durchführen und Rechenzeitverteilung analysieren.
- [ ] [P2] Einsatz von Swift-Protokollen vertiefen und gezielt anwenden.
- [ ] [P2] Klassen vs. Strukturen anhand von Laufzeit- und Speicherprofil bewerten und entscheiden.
- [ ] [P3] GPU-Rechenleistung evaluieren und ggf. nutzen.

Hinweis: Priorisierung (P0/P1/P2) wird später festgelegt; aktuell P? als Platzhalter. Verweise: README.md, ProjectNotes.md, BENCHMARKS.md, ./mixes/Chatverlauf.txt.

## Vorschlag: Benchmark-Helfer (P?)

Einfacher Benchmark-Utility (Swift) zur Messung von Laufzeit und optional Speicher, bevorzugt DEBUG-only. Integration als kleine Helferfunktionen.

- [ ] [P?] Utility anlegen (z. B. `Benchmark.swift`) mit ContinuousClock/measure.
- [ ] [P?] Beispiel: Messung für Triplet-/Block-/Brick-Berechnungen.
- [ ] [P?] Ausgabeformat an Benchmark-Kopf (BENCHMARKS.md) anlehnen.
- [ ] [P?] Optional: Schalter/Flags für Iterationen/Warmup.

