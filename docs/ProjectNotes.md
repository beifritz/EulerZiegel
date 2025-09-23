# ProjectNotes

Diese Datei ergänzt die README und enthält sitzungsnahe Hinweise, die Assistenten zuerst lesen sollen.

## Arbeitsabsprachen (Working Agreement)

- Bitte diese Datei (ProjectNotes.md) zu Sitzungsbeginn lesen.
- To-Dos und Aufgaben werden in der Datei ISSUES.md geführt.
- Konzepte, Ideen, Entscheidungen und sitzungsnahe Notizen kommen hier in ProjectNotes.md.
- Entscheidungen werden im Abschnitt „Entscheidungen & Begründungen (Decision Log)“ dokumentiert.
- Am Ende jeder Sitzung: Nächste Schritte hier notieren und in ISSUES.md spiegeln.

## Dateirollen (Files of Record)

- README.md – Überblick über Projekt, Setup und Ziele.
- ProjectNotes.md – Arbeitsabsprachen, Konzepte, Entscheidungen, Sitzungsnotizen.
- ISSUES.md – Aufgabenliste/To-Dos (Quelle für Planung und Nachverfolgung).

## Sitzungsstart-Vorlage

Bitte:
1. Lies die Abschnitte „Arbeitsabsprachen (Working Agreement)“ und „Dateirollen (Files of Record)“ in ProjectNotes.md.
2. Fasse die wichtigsten Punkte in 3–5 Stichpunkten zusammen.
3. Bestätige, dass du:
   - ISSUES.md für To-Dos verwendest,
   - ProjectNotes.md für Konzepte, Entscheidungen und Sitzungsnotizen nutzt,
   - Entscheidungen im Abschnitt „Entscheidungen & Begründungen (Decision Log)“ einträgst.
4. Nenne die Dateien, die du für diese Sitzung berücksichtigen wirst.
5. Starte dann mit den vereinbarten nächsten Schritten.

## Konzepte & Ideen vom Bot

- (Platz für Brainstorming, Architekturansätze, Skizzen)

## Entscheidungen & Begründungen (Decision Log)

- [2025-09-23] Entscheidung: README + ProjectNotes als gemeinsame Quelle der Wahrheit nutzen; To-Dos verbleiben in ISSUES.md.  
  Begründung: Klare Trennung von Regeln/Kontext (README), Sitzungsnotizen/Entscheidungen (ProjectNotes) und Aufgaben (ISSUES) verhindert Doppelpflege und Kontextverlust.  
  Betroffene Dateien: README.md, ProjectNotes.md, ISSUES.md

- [2025-09-23] Entscheidung: Nächste Schritte aus ./mixes/Chatverlauf.txt übernehmen (P? in ISSUES).  
  Begründung: Historische Chat-Erkenntnisse sichern und priorisierbar machen; spätere P0/P1/P2-Zuordnung möglich.  
  Betroffene Dateien: ./mixes/Chatverlauf.txt, ProjectNotes.md, ISSUES.md

- [2025-09-23] Entscheidung: Eine einzige kanonische README im Projektwurzelpfad (./README.md) nutzen; zusätzliche README-Inhalte nach ./docs/ verschieben und dort als thematische Dokus führen.  
  Begründung: Root-README ist Standard (GitHub, IDEs, Onboarding). Detail-/Hilfsdokumente gehören nach ./docs/, um Doppelpflege und Verwirrung zu vermeiden.  
  Betroffene Dateien: README.md, README-docs.md, README-swift-argument-parser.md, ProjectNotes.md, ISSUES.md, ./docs/*

- [2025-09-23] Sitzungshinweis: Alte README-Dateien via File Inspector entfernt; Commit & Push erfolgen nach Sitzungsende.
  Begründung: Aufräumen der Root-Struktur; Inhalte wurden/werden nach ./docs/ verschoben; Verweise werden im Anschluss geprüft.
  Betroffene Dateien: README-*, ./docs/*

- [2025-09-23] Entscheidung: To-Dos zentral in einer einzigen Datei (./ISSUES.md im Projektroot) verwalten; keine weiteren To-Do-Dateien.
  Begründung: Vermeidung von Doppelpflege; klare Quelle der Wahrheit für Planung und Nachverfolgung.
  Betroffene Dateien: ISSUES.md, ProjectNotes.md, README.md

## Nächste Schritte

- [P0] Alte READMEs final entfernen/migrieren; Commit + Push durchführen (Root-README bleibt kanonisch, Detailinhalte nach ./docs/ verschoben; Links prüfen).
- [P0] Aus ./mixes/Chatverlauf.txt abgeleitete Start-Issues in ISSUES.md anlegen/spiegeln (siehe unten P1-Liste).
- [P1] GitHub-Meilensteine v0.1–v0.4 gemäß docs/MILESTONES.md anlegen.
- [P1] Start-Issues konkretisieren:
  - „CLI-MVP: Brute-Force bis 10.000“
  - „Primitive Tripel: m–n/i–j-Generator“
  - „Benchmark: Array vs. Set Lookup“
- [P1] Link- und Struktur-Check: README-Verweise auf ./docs/ aktualisieren; keine verwaisten README-Dateien referenzieren.

- README.md mache noch schnell für die Links wieder so ein Symbol ➡️
- so ein Committext zum Schluss wäre auch schön

Hinweis: Relevante Punkte sind in ISSUES.md als To-Dos (P0/P1) gespiegelt.

## Offene Fragen / Unklarheiten

- …

## Ergänzungen (frei)



