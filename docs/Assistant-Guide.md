# Assistant-Guide (Hinweis)

Diese Datei ist ein Verweis. Bitte den aktuellen Leitfaden hier lesen:

➡️ ./docs/Assistant-Guide.md

## Gedächtnisstütze
- Chat-Sprache: Deutsch.
- Dateien: README (Überblick), ProjectNotes (Notizen + Decision Log), ISSUES (To-Dos).
- Doku: Detailinhalte unter ./docs/.
- Workflow: Entscheidungen ins Decision Log; To-Dos in ISSUES spiegeln (P0/P1).
- Überübernächster Code-Slot: `--limit` für CLI, kleiner Benchmark-Helper, Mini-Test.
- Rechtschreibfehler automatisch korregieren en,de
- Auf möglich Umformulierungen hinweisen, nicht extra scannen nur beim aktuellen Bearbeiten
- wenn VI CA Anweisung textet so umformulieren das CA es bessert versteht 

## Sitzungs-Init

Kurzer Start-Check (3–7 Minuten), um Kontext und Ziele zu schärfen.

- Ziele klären: Was soll heute konkret erreicht werden? (max. 1–3 Outcomes)
- Kontext laden: README.md, ProjectNotes.md (Decision Log), ISSUES.md (P0/P1) überfliegen
- BOT-SCOPE beachten: Erst ALLOWLIST-Dateien öffnen; SKIPLIST nur auf Nachfrage
- Zusammenfassung (3–5 Stichpunkte) aus ProjectNotes.md notieren
- Rahmenbedingungen: Zeitbox, Plattform (CLI/SwiftUI), keine Drittlibs ohne Bedarf
- Plan skizzieren: 1–3 Schritte (klein, commit-freundlich)
- Risiken/Abhängigkeiten: kurz benennen (z. B. große Datensätze in mixes/)
- Artefakte definieren: Code, Doku-Update, Benchmarks, Mini-Tests

Optional:
- mixes/-Ordner: Falls externe Quellen nötig sind, gezielt referenzieren (nicht automatisch laden).
- Log-Level/Verbosity für CLI-Läufe festlegen (reproduzierbare Ausgaben).

## Sitzungs-Exit

Sauberer Abschluss (5 Minuten), um Nachvollziehbarkeit zu sichern.

- Ergebnisse: Was wurde erreicht? (kurze Liste)
- Änderungen dokumentieren:
  - ProjectNotes.md: Entscheidung(en) + kurzer Sitzungsabschluss
  - ISSUES.md: Neue/angepasste To-Dos (P0/P1), Next Steps
- Review-Check (Doku): README-Links (➡️), Pointer-Dateien, ./docs/ Konsistenz
- Code-Check: Diff überfliegen, offensichtliche Redundanzen/Dead Code entfernen
- Offene Fragen: 1–3 Punkte für nächste Sitzung sammeln

Hinweise:
- Pointer-Strategie: Root-Dateien nur als Verweis; kanonische Inhalte unter ./docs/
- Token-Disziplin: Nur relevante Dateien laden (BOT-SCOPE).
- Konsistenz: Deutsch als Doku-Sprache; Code/API in Originalsprache mit kurzer Einordnung.

### mixes/ Richtlinie
- mixes/ ist im Repo per .gitignore ausgeschlossen; Unterordner wie mixes/WB-\* sollen leer bleiben (nur temporäre Ablage).
- Wenn Dateien bereits getrackt sind: mit Index bereinigen


