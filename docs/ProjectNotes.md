# Project Notes & Decision Log

**Hinweis:** Für Kommentare, Entscheidungen und Vorschläge nutzen wir ein Kürzel-System (siehe [KURZEL.md](KURZEL.md)).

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

- [2025-09-25] Entscheidung: Ordner „mixes/VomWebBot“ in „mixes/WB-OpenAI“ umbenannt.
  Begründung: Klarere Herkunftsbenennung der WebBot-Quellen; Konsistenz mit bestehender Struktur (WB-OpenAI, WB-Claude).
  Betroffene Dateien: ProjectNotes.md (Verweis), mixes/* (Ordnerstruktur)

- [2025-09-24] Entscheidung: Deutsch als verbindliche Standardsprache für Assistenten (CA/WB); keine automatische Umschaltung auf Englisch.
  Begründung: Konsistenz in der Doku und Kommunikation; Missverständnisse vermeiden. Ausnahmen: Code/API/Zitate in Originalsprache mit kurzer deutscher Einordnung.
  Betroffene Dateien: ROLE-PROMPTS.md, ProjectNotes.md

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

- [2025-09-23] Entscheidung: Assistant-Guide kanonisch unter ./docs/Assistant-Guide.md; Root-Assistant-Guide.md ist nur ein Verweis.
  Begründung: Eine Quelle der Wahrheit verhindert Doppelpflege; Root-Datei dient als Gedächtnisstütze/Pointer.
  Betroffene Dateien: ./docs/Assistant-Guide.md, Assistant-Guide.md

- [2025-09-23] Entscheidung: Doku-Grundgerüst angelegt (Milestones, Issues-Leitfaden, Swift-Argument-Parser-Kurzleitfaden).
  Begründung: Schneller Start mit klaren Ankerpunkten; konsistente Verweise aus README.
  Betroffene Dateien: ./docs/MILESTONES.md, ./docs/ISSUES.md, ./docs/Swift-Argument-Parser.md, README.md

- [2025-09-24] Entscheidung: Root-README-SAP (README-swift-argument-parser.md) nur als Verweis nutzen; kanonische Datei liegt unter ./docs/Swift-Argument-Parser.md.
  Begründung: Vermeidung von Doppelpflege; Root-Datei dient nur als Pointer auf die Detail-Doku.
  Betroffene Dateien: README-swift-argument-parser.md, ./docs/Swift-Argument-Parser.md, README.md

## Nächste Schritte

- [P0] Root-Pointer vereinheitlichen: README-swift-argument-Parser.md → kurzer Verweis auf ./docs/Swift-Argument-Parser.md (Doppelpflege entfernen)
- [P0] Review-Checkliste: Links in README.md (➡️) erneut prüfen
- [P1] mixes/ Umgang dokumentieren (Assistant-Guide ergänzen; Skiplist in BOT-SCOPE bestätigt)
- [P1] Commit & Push: "docs: Pointer bereinigt; ProjectNotes aktualisiert (Sitzungsabschluss 2025-09-24)"

### Ergänzung: Sofort-To-Dos aus Offene Fragen

- [P1] Concurrency-Leitlinie/MainActor entwerfen (Kurzleitfaden + Codebeispiele) – siehe ISSUES.md
- [P1] Algorithmusvergleich vorbereiten: mixes/AltesProjekt/ vs. Tripel/Heuristik (gemeinsamer Benchmarkfall, Limit=10_000)
- [P2] Research-Notiz „Perfect Cuboid“ anlegen (Forschungsstand + Referenzen)
- [P2] Quake Fast Inverse Square Root evaluieren (Vergleich vs. simd/Accelerate)

## Review-Checkliste Doku (kurz)

- [ ] README: Hinweis auf ./docs/ vorhanden; ➡️-Links funktionieren
- [ ] Assistant-Guide: ./docs/Assistant-Guide.md vorhanden; Root-Guide verweist korrekt
- [ ] Milestones: ./docs/MILESTONES.md mit v0.1–v0.4
- [ ] Issues-Leitfaden: ./docs/ISSUES.md vorhanden und in README verlinkt
- [ ] Altlasten: Alte README-Dateien entfernt/verschoben; keine toten Links

## Sitzungsabschluss (2025-09-23)

- Doku-Grundgerüst steht: Assistant-Guide (kanonisch unter ./docs/), Milestones, Issues-Leitfaden, Swift-Argument-Parser-Kurzleitfaden.
- README-Doku-Hinweis ergänzt; ➡️-Links konsolidiert; Issues-Leitfaden verlinkt.
- ISSUES.md: Start-Issues konkretisiert (CLI-MVP, Primitive Tripel, Benchmark Array vs Set) + Meilenstein-Aufgabe erweitert.
- Nächste Schritte (spiegeln in ISSUES): P0 Link-/Struktur-Check finalisieren, P1 Altlasten-Check, Commit & Push.
- README: Grundlagen (Kurzfassung) eingefügt.

## Grundlagen des Projekts – Prompt-Seed

Kopierfertige Seeds für README (kurz) und Assistant-Guide (ausführlich). Diese Texte dienen als Ausgangspunkt und können im nächsten Slot verfeinert werden.

### Kurzfassung für README


## Nächster Slot (Plan)

Zeitbox 30–120 Min (ohne Code-Overhead):
- heute Verstänisfragen, smalltalk
- siehe offene Fragen
- keine Änderungen an Dateien vornehmen, außer den Abschluss der Sitzung durch CA

CA: ab hier verschieben wir alles auf din nächsten Slot 
- !!! Dateien vom WebBot !!!, liegen im Ordner "mixes/WB-OpenAI" rekursiv einlesen, von dem Path wusster der WB nichts, er ging davon aus, glaube ich, ich lege diese unter docs ab.
- README: „Grundlagen (Kurzfassung)“ ggf. durch externen Bot-Text ersetzen (konsistenter Stil, keine Widersprüche)
- Assistant-Guide (docs): Ausführliche Fassung vom externen Bot integrieren (Abschnitte, klare Überschriften)
- Verweise prüfen/aktualisieren (README ↔︎ docs/Assistant-Guide.md)
- ISSUES: Folgeaufgaben anlegen (Feinschliff, offene Fragen, Tests/Benchmarks vorbereiten)
- mixes Ordner benutze ich weiter hin so als Schnittstelle für Projekt fremde Dateien, das kannst du in der Assistant-Guide einbauen

Optional (wenn Zeit):
- Mini-Check: Doku-Lint (Rechtschreibung, tote Links)
- Notiz im Decision Log: „Grundlagen-Text aus externer Quelle integriert“
- weiters Thema mit dem WB war: gitignore und die Datein/Ordner die von dir gelesen werden sollen (Tokens sparen), da schaue ich noch mal beim WB nach

## Offene Fragen / Unklarheiten
- MainActor, dazu wurde ich vom Compiler schon mal aufgefordet das einzubauen.
	- Ich gehe davon aus das der Compiler wenn möglich Code in Theads aufteilen will, ich aber code das manche sachen im mainThead laufen müssen. Frage an CA: Passt das so?
	- Ja, mit Theads möchte ich mich auch novch auseonander setzen
- ein Ordner heiß mixes, regulär wird doch dafür misc genommen oder? Verständnisfrage an CA: wie das?
- maxmaler Brick den mein aktueller Mac finden könnte, welcher Algorithmus wird das wohl sein
- soweit ich weiß ist es nicht bekannt ob es einen perfekten Ziegel überhaupt gibt. Ich vermuter der ist dan größer als das Universum.
- Quake Code, ich schon mal kurz getestet, Resultat war nicht so toll
- Welche md Dateien darf/soll VI bearbeiten, welche werden von CA only verwaltet
- Github verwenden, wegen zugriff vom WebPortal-ChatBot.
	- Ist das sinnvoll?
	- Bringt das noch andere Vorteile?
	- Probleme mir Synology - GitServer mit Bot besprechen : Das habe ich heute mit dem [WB] besprochen, das fixe ich nachher
- Rangfole der Prios? P0 = sehr wichtig, P2 = wichtig, P3 = schön zu haben
	- oder den Rang umkehren?
	- ggf. Prioranglist hinterlegen in der ISSUS.md
- wie soll dieser Abschnitt "Nächste Schritte" bearbeitet werden? vom CA automatisch oder VI manuell
- in issus: Offen (Backlog, P?) oder alle Prios P? bearbeit VI wenn Frage: Rangfole der Prios? geklärt ist

## Sitzungsabschluss (2025-09-24)

- SSH-Config (außerhalb des Projekts) überarbeitet: Defaults kommentiert/kompakt, Redundanzen entfernt; Test erfolgreich.
- Doku-Entscheidung festgehalten: Root-README für Swift Argument Parser nur als Pointer; kanonische Doku unter ./docs/.
- To-Dos aktualisiert (siehe "Nächste Schritte").

### Doku-Review (Kurz-Check)
- [x] README verweist auf ./docs/ (➡️-Links vorhanden)
- [x] Swift Argument Parser: kanonische Datei unter ./docs/Swift-Argument-Parser.md
- [x] BOT-SCOPE: mixes/ als Schnittstelle erwähnt; Skiplist enthält mixes/
- [ ] Pointer-Datei im Root bereinigt (README-swift-argument-parser.md)

### Notizen
- mixes -> misc
- Bei nächster Sitzung: Pointer-Datei final kürzen oder entfernen; anschließend Link-Check laufen lassen.
- VI hat am 24.09 mit Claude WebBot sich aus getauscht, Ergebnisse liegen unter mixes/WB-Claude, kann man berücksichten. 
	- CA Prüfung mit kurzem Output zB: 80% haben wir schon, 10% neu, rest%
	- VI will aber wenig Datein fürs Managment, Konflikt
	- VI Vorschlag: Dateien für CA separieren, denn wenn das Projekt GitHub & Co verfügbar ist, braucht das kein Mensch zu lesen
	- die Abarbeitung erfolgt später, erst wenn VI go gibt


## Sitzungsabschluss (2025-09-25)

- Dauer: 180 Min
- Ergebnis: Smalltalk mit CA über altes Eulerziegel-Projekt war toll; die ultimative Antwort blieb aus, weil der Chat eingeknickt ist.
- Änderungen: keine
- Entscheidungen: keine (Decision Log aktualisiert: ja)
- Nächste Schritte: [P0] mixes, [P1] —
