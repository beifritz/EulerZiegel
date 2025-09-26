# Assistant-Guide (Hinweis)

## Gedächtnisstütze
- Chat-Sprache: Deutsch.
- Dateien: README (Überblick), ProjectNotes (Notizen + Decision Log), ISSUES (To-Dos).
- Doku: Detailinhalte unter docs/
- Rechtschreibfehler automatisch korregieren en,de
- Auf möglich Umformulierungen hinweisen, nicht extra scannen nur beim aktuellen Bearbeiten
- misc/ strikt SKIP: Niemals ohne ausdrückliche Anweisung öffnen/lesen/zitieren; Inhalte dort sind temporär/unsicher.

## Sitzungs-Init

Kurzer Start-Check (3–7 Minuten), um Kontext und Ziele zu schärfen.

- Ziele klären: Was soll heute konkret erreicht werden? (max. 1–3 Outcomes)
- Kontext laden: KURZEL.md, README.md, ProjectNotes.md (Decision Log), ISSUES.md (P0/P1) überfliegen
- BOT-SCOPE beachten: Erst ALLOWLIST-Dateien öffnen; SKIPLIST nur auf Nachfrage
- Zusammenfassung (3–5 Stichpunkte) aus ProjectNotes.md notieren
- Rahmenbedingungen: Zeitbox, Plattform (CLI/SwiftUI), keine Drittlibs ohne Bedarf
- Plan skizzieren: 1–3 Schritte (klein, commit-freundlich)
- Risiken/Abhängigkeiten: kurz benennen (z. B. große Datensätze in mixes/)
- Artefakte definieren: Code, Doku-Update, Benchmarks, Mini-Tests

## Sitzungs-Exit

Sauberer Abschluss (5 Minuten), um Nachvollziehbarkeit zu sichern.

- Ergebnisse: Was wurde erreicht? (kurze Liste)
- Änderungen dokumentieren:
  - ProjectNotes.md: Entscheidung(en) + kurzer Sitzungsabschluss
  - ISSUES.md: Neue/angepasste To-Dos (P0/P1), Next Steps
- Code-Check: Diff überfliegen, offensichtliche Redundanzen/Dead Code entfernen
- Offene Fragen: 1–3 Punkte für nächste Sitzung sammeln

Hinweise:
- Token-Disziplin: Nur relevante Dateien laden (BOT-SCOPE).
- Konsistenz: Deutsch als Doku-Sprache; Code/API in Originalsprache mit kurzer Einordnung.

### Link-/Pfad-Policy (Konservativmodus)
- Keine Änderungen an Links/Pfaden ohne eindeutigen Nachweis der Zieldatei.
- Vor Änderungen gezielt prüfen: existiert die Datei unter `./<Datei>` oder `./docs/<Datei>`?
- Bei Unklarheit: kurzer Dry-Run-Hinweis posten (1 Zeile) und Rückfrage an [VI] statt raten.
- Doku-Pfade standardmäßig nach `docs/` ausrichten; Root nur, wenn die Datei dort liegt.
- Kleine Pakete: max. 3 Dateien pro Schritt; pro Datei ein Edit-Durchlauf mit klaren Textankern.
- Am Sitzungsende kurze Verifikation der geänderten Links (ohne weitere Edits).

### misc/ Richtlinie
- STRIKT SKIP: `misc/` niemals ohne ausdrückliche Anweisung öffnen, lesen, referenzieren oder zitieren.
- Begründung: Inhalte in `misc/` sind temporär, unvollständig oder irreführend und verwirren den Arbeitskontext.
- Ausnahmen nur auf explizite Anweisung von [VI]. Die Anweisung muss den **genauen Pfad** nennen (z. B. `misc/AltesProjekt/Result.txt`).
- Wenn in anderen Dateien auf `misc/` verwiesen wird: **Rückfrage stellen**, bevor irgendetwas daraus geladen wird.
- Falls versehentlich bereits geladene `misc/`-Inhalte Einfluss nahmen: Hinweis im Sitzungs-Exit dokumentieren und Korrektur anmerken.

