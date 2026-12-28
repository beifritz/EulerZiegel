# AGENTS.md

## Sprachregel (Deutsch als Standard)
- Standardantwortsprache: **Deutsch**.
- Antworten möglichst knapp und eindeutig formulieren.
- Keine automatische Umschaltung auf Englisch, auch wenn Eingaben gemischt sind.
- Ausnahmen: Code, API-Bezeichner, Fehlermeldungen und Zitate dürfen in Originalsprache bleiben; in diesen Fällen eine kurze deutsche Einordnung/Summary voranstellen, wenn sinnvoll.
- Bei expliziter Anweisung durch [VI] kann temporär auf Englisch geantwortet werden; danach wieder Deutsch.

## Mathematische Formeln im Chat

- Formeln als LaTeX in Codeblöcken mit Sprachkennung `latex` ausgeben, damit sie im Xcode-Chat unverfälscht kopierbar bleiben.
- Kurze Formeln möglichst auf einer Zeile halten und bei Bedarf in normalem Text erläutern.
- Die mathematische Bedeutung darf durch die Formatierung nicht verändert werden.

## Arbeitsweise
- Aufgaben in der aufgeführten Reihenfolge und in kleinen, überprüfbaren Schritten bearbeiten.
- Zu Beginn eines neuen Chats `docs/Projektkontext.md` für die Hintergründe und den ersten offenen Meilenstein in `docs/ProjectNotes.md` für den aktuellen Auftrag lesen.
- Vor Änderungen `README.md`, `CHANGELOG.md` und die für die Aufgabe relevante Projektdokumentation beachten.
- Änderungen angemessen validieren:
  - Codeänderungen bauen und relevante Tests ausführen.
  - Dokumentations- und Git-Änderungen auf Konsistenz prüfen.
- Keine fachlich unabhängigen Änderungen ohne vorherige Abstimmung vornehmen.
- Bei jedem Themenwechsel den Stand des alten Themas in `docs/ProjectNotes.md` nachziehen.
- Abgeschlossene Arbeiten und wichtige Entscheidungen im `CHANGELOG.md` festhalten.

## Testpflege

- Bei größeren Änderungen die betroffenen Tests und vor einem Meilenstein
  die Testsuite auf überholte Annahmen, doppelte Fälle und wirkungslose
  Prüfungen durchsehen.
- Bei ausschließlich aus Tests aufgerufenem Code in `Sources/` zuerst den
  produktiven Einstieg prüfen. Entbehrliche Umwege entfernen und reine
  Testhilfen im Testtarget halten. Dokumentierte öffentliche APIs,
  Vorschauen und Fehlerpfade bei der Bewertung berücksichtigen.
- Vor dem Entfernen eines Tests prüfen, wo seine fachliche Aussage erhalten
  bleibt. Fehlerhafte Erwartungen am aktuellen Vertrag überprüfen und
  echte Regressionen im Produktivcode beheben.

## Begriffe und Glossar

- Begriffe in Chat, Code, Texten und Dokumentation am [Glossar](docs/Glossar.md) ausrichten.
- Verwendet [VI] einen Begriff falsch, missverständlich oder abweichend vom Glossar,
  kurz darauf hinweisen und den Glossarbegriff nennen, z. B. „Bereichsgröße“ →
  „Paketgröße“. [VI] will sich so selbst an das Glossar gewöhnen.
- Den Hinweis knapp halten und die Aufgabe nicht unterbrechen. Bei echter Mehrdeutigkeit
  vor dem Handeln nachfragen.
- Fehlt ein Begriff im Glossar oder passt er nicht mehr, einen Eintrag vorschlagen.

## Projektordnung

- Ordne Änderungen in Code, Tests, Profilen und Dokumentation fachlich ein.
  Orientiere dich bei Ablage, Namen und Stil am jeweiligen Bereich.
- Die Bereiche sind: `Core`, `Configuration`, `Storage`, `GUI`, `CLI`, `Profiles`.
  Wo Grenzen oder Konventionen unklar sind, beschreibe die offene Frage anhand
  eines Beispiels in `docs/ProjectNotes.md`.

## Entwurfsprinzipien

SOLID ist eine Orientierungshilfe, kein Selbstzweck. Wenige, gut begründete Regeln
sind besser als ein vollständiges Regelwerk. Im Zweifel gilt: einfacher Code, der
das Richtige tut, ist besser als eleganter Code, der das Falsche abstrahiert.

- **Korrektheit vor Struktur.** Erst wenn Ergebnisse stimmen und Checks grünen,
  lohnt sich Aufräumen.
- **Abstraktion nur mit konkretem Anlass.** Kein neues Protokoll, kein neuer Wrapper,
  keine neue Schicht ohne nachgewiesenen Nutzen im vorliegenden Code. YAGNI.
- **Außen flexibel, innen konkret.** Strategien und Suchwege einmal zur Laufzeit
  wählen (`…Work`-Muster); in Hotpaths und inneren Schleifen konkrete Typen,
  keine `any`, keine Laufzeit-Dispatch.
- **Struktur folgt Fachlichkeit.** Ordner, Dateinamen und Typnamen sollen das
  fachliche Konzept erkennen lassen – nicht den Implementierungsweg.
- **Aufräumen gehört zur Aufgabe.** Nach einer Erkenntnis oder einem Umbau den
  betroffenen Bereich hinterlassen wie man ihn vorgefunden haben möchte.
  Tote Kommentare, veraltete Namen und leere Wrapper entfernen.
- **Vorhandene Werkzeuge zuerst.** Auswertungen, Exporte und Anschauungen zuerst mit
  vorhandener Software außerhalb der App erproben (TablePro, Python, Numbers, GeoGebra).
  Erst wenn sie sich dort als brauchbar erweisen, entscheidet [VI] über eine Aufnahme in den Code.
- **Keine eigenmächtigen Umbauten.** Strukturänderungen (neue Protokolle, Dateien
  verschieben, Typen umbenennen) nur nach Abstimmung mit [VI].

## Anweisungen in Markdown

- Dauerhafte Regeln hier nach Thema bündeln. Pro Stichpunkt eine Regel formulieren.
  Bei Bedarf die Bedingung voranstellen, etwa „Beim Merge nach main …“.
- Offene Aufgaben in `docs/ProjectNotes.md` führen, die Bedienung der App in `docs/Anleitung.md`,
  CLI-Einzelheiten in der Optionstabelle der CLI (Manpage, `--help`); `README.md` bleibt Einstieg.
  Anweisungen an einer Stelle pflegen und andernorts darauf verweisen.
- Offene Arbeit in Meilensteinen planen. Jeder Meilenstein hat Ziel, wenige Schritte
  und Prüfung und endet mit einer Minor-Version. Den Backlog nach ABC ordnen
  (A bald, B später, C nur mitnehmen, dazu „Geparkt“), je Eintrag den Bereich der Quellstruktur voran.
- Neue Ideen als eine Zeile im Ideen-Eingang der Projektnotizen festhalten. Sie ändern
  keinen laufenden Meilenstein. Beim Abschluss eines Meilensteins entscheidet [VI]
  über Meilenstein, Backlog, Entwurf oder Verwerfen.
- Bei verworfenem Umfang die spätere Andockstelle im Code als „Später andocken“ notieren.
- Jede offene Aufgabe einmal führen. Bei Abschluss, Übernahme oder Verwerfung
  aus den Projektnotizen entfernen. Entscheidungen im Changelog festhalten,
  Messungen im Forschungslog. Pausierte Experimente bleiben offen.
- Für kurze Aufgaben reicht ein Stichpunkt. Mehrteilige Anleitungen erhalten eine
  sprechende Überschrift und folgende Abschnitte in dieser Reihenfolge.
  Nur Abschnitte mit Inhalt verwenden.
  1. **Ziel** – Was soll am Ende möglich sein?
  2. **Voraussetzungen** – Was muss vorliegen oder vorher gelesen werden?
  3. **Umfang** – Welche Grenzen und Entscheidungen gelten?
  4. **Vorgehen** – Was ist in welcher Reihenfolge zu tun? Schritte nummerieren.
  5. **Prüfung** – Woran erkennt man, dass das Ziel erreicht ist?
- Bei einer Entscheidung die betroffenen Anweisungen direkt aktualisieren und
  überholte Varianten entfernen. Die Entscheidung im `CHANGELOG.md` festhalten.

## Git und Versionierung
- Regulär auf `develop` arbeiten.
- Unter `docs/Experimente/` erhält jedes Experiment einen eigenen Ordner für
  seine Dokumentation, Skripte und alle zugehörigen Dateien.
- Jedes Experiment erhält eine `README.md` als Einstieg und einen Eintrag
  im [Experimentverzeichnis](docs/Experimente/README.md).
- Für Experimente Ausgangsstand auf `develop` committen und `experiment/...` erstellen.
- Erfolgreiche Experimente geprüft nach `develop` übernehmen und den Branch löschen.
- Verworfene Experimente löschen oder bei weiterem Nutzen unter `archive/...` erhalten.
- Pausierte Experimente bleiben als `experiment/...` bestehen; ihr Stand wird unter
  `docs/Experimente/` zusammengefasst und in `docs/ProjectNotes.md` als offen geführt.
- Nur geprüfte Meilensteine nach `main` übernehmen.
- Ergebnisdaten: Die Dev-Datenbank (`Daten/dev.sqlite`, nicht in git; von den CLI-Schemes
  über `EULERZIEGEL_STORE` gesetzt) gilt für `develop` und Experimente ohne Schemaänderung. Experimente, die das Schema ändern,
  nutzen eine eigene Datei (`--store <Datei>` bzw. `EULERZIEGEL_STORE`). Referenzdaten
  kommen später aus geprüften `main`-Ständen.
- Versionen werden auf `develop` vergeben, Tags nur auf `main`; nicht jede Version erhält einen Tag.
- Zwei Versionslinien mit eigenen Buildnummern führen. Die Anwendung umfasst GUI, CLI,
  Configuration und Storage. Das Framework `EulerZiegelCore` hat seine eigene Version.
- Bei Änderungen ausschließlich an der Anwendung bleiben Core-Version und Core-Build unverändert.
- Bei einer neuen Core-Version auch die Anwendung erhöhen, die den Core ausliefert.
- Je betroffener Linie Minor (`0.x.0`) für einen abgeschlossenen Arbeitsblock oder geändertes
  Verhalten erhöhen, insbesondere für neue Suchverfahren im Core und Schema- oder
  Prüfablaufänderungen in der Anwendung.
- Je betroffener Linie Patch (`0.x.y`) bei reinen Fehlerbehebungen, Doku- oder Ausgabeänderungen erhöhen.
- Bei jedem Versionssprung und jedem Archiv-Build der jeweiligen Linie
  `CURRENT_PROJECT_VERSION` um 1 erhöhen. Ein App-Archiv erhöht allein den Anwendungsbuild.
- `MARKETING_VERSION` und `CURRENT_PROJECT_VERSION` in Debug und Release für die Anwendung
  auf Projektebene setzen. App, CLI und Tests erben die Werte. Die Core-Werte direkt am
  Target `EulerZiegelCore` setzen.
- Beim Versionssprung `[Unreleased]` im `CHANGELOG.md` im selben Commit zu
  `## [x.y.z] - Datum` mit der Anwendungsversion abschließen. Beide Versionen und Builds
  im Abschnitt nennen. Betreff `Version x.y.z (Build n)`.
- Beim Merge nach `main`:
  1. Prüfen, dass der übernommene Stand eine abgeschlossene Version ist (sonst vorher Versionssprung).
  2. `CHANGELOG.md` auf Vollständigkeit prüfen.
  3. Alle Diagramme unter `docs/diagramme/` mit dem Code abgleichen (Core: alle Suchwege,
     Add-ons/Hooks, Hotpath-Schleifen; Storage: Tabellen und Schemaversion; Anwendung und
     GUI: Bereiche und Typen), bei Bedarf aktualisieren und rendern. `docs/diagramme/rendern.sh -c` muss ohne Befund enden.
  4. Den Stand bauen und die relevanten Tests ausführen.
  5. Mit `git merge --no-ff` übernehmen. Betreff `Release x.y.z zusammenführen [VI]`; der Rumpf
     nennt die übernommenen Versionen seit dem letzten Tag, abgeschlossene Meilensteine und
     die fünf bis acht wichtigsten Änderungen als Stichpunkte und verweist auf `CHANGELOG.md`.
  6. Jeden Merge mit einem annotierten Git-Tag zur Anwendungsversion im Format
     `vMAJOR.MINOR.PATCH` versehen. Erste Zeile `EulerZiegel x.y.z (Build n) mit Core a.b.c
     (Build m)`, darunter dieselben Stichpunkte wie im Merge-Commit. Der Changelog bleibt die
     ausführliche Quelle und wird nicht kopiert.
  7. Vom getaggten Stand ein Archiv mit GUI und CLI bauen: `xcodebuild archive` mit Scheme
     `EulerZiegelApp (Release)` und `generic/platform=macOS` nach
     `build/EulerZiegel-x.y.z-n/` (Archiv, `…-Universal.zip` der App, `archive.log`;
     `build/` ist nicht in git). Das erste Archiv einer Version nutzt deren Build.
  8. `main` nach `develop` zurückführen (`git merge --no-ff main`), damit der Tag von
     `develop` aus erreichbar ist und `git describe` in den Laufdaten den Meilenstein nennt.
- Während der Aufbau- und Forschungsphase Versionen unter `1.0.0` verwenden.
- Pushen nur durch [VI] oder nach ausdrücklicher Freigabe.
- Diagramm-SVGs unter `docs/diagramme/` sind erzeugt: nie von Hand bearbeiten, bei Konflikten
  neu rendern. Je Klon den Hook aktivieren: `git config core.hooksPath .githooks`.

## Helfer

- Helfer (Subagenten) nur auf Wunsch von [VI] starten, für abgegrenzte Nebenarbeiten
  wie Messungen, Aufräumen oder Zombie-Tests.
- Ein Helfer arbeitet in einem eigenen git worktree auf `task/<name>` mit eigenem
  `-derivedDataPath`, ändert weder `develop`, Versionen noch `CHANGELOG.md` und meldet
  Commit, Build- und Testergebnis sowie einen Vorschlag für die Changelog-Zeile.
- Übernahme nach Prüfung mit `git merge --no-ff task/<name>` (Betreff
  `Auftrag <name> übernehmen`), danach Worktree und Branch entfernen.

## Commit-Messages
- Aufbau nach Git-Konvention: Betreffzeile, Leerzeile, optional Rumpf, Leerzeile, Trailer.
- Betreff auf Deutsch, knapp (Richtwert ≤ 72 Zeichen, inhaltlich vor Länge),
  Muster `<Bereich/Experiment>: <was> [VI|CA]`, z. B.
  `Experiment test-zombies: Testcode aus Produktivcode entfernen [VI]`;
  Merge eines Experiments: `Experiment <name> übernehmen`.
- Rumpf bei Bedarf: was und warum, wichtige Zahlen/Messwerte, Offenes; Zeilen ≤ ~90 Zeichen.
- Trailer: der ausführende Agent als `Co-Authored-By: <Agent/Modell> <Adresse>`,
  z. B. `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`; andere Agenten
  mit eigener Kennung, damit die Herkunft erkennbar bleibt.

## Kommentare (Swift‑DocC)
- „///“-Kommentare über öffentlichen APIs und über internen Typen bzw. Funktionen mit
  nicht offensichtlichem Algorithmus oder Vertrag.
- Struktur: kurzer Überblick; - Parameters; - Returns (und - Throws bei Bedarf).
- Kommentare beschreiben den aktuellen Stand; Historie (frühere Namen, Commits,
  „bisher“) gehört in den `CHANGELOG.md`.

## Kernregeln für Code
-  Minimal‑invasive Änderungen; Kommentare mitziehen.
- Sichtbare Texte im Core nur zusammen mit einer fachlichen Core-Änderung anpassen,
  damit kein eigener Core-Versionssprung entsteht; bis dahin im Backlog unter C mit Bereich `Core` führen.
- Neue Oberflächentexte glossartreu und lokalisierbar anlegen (String Catalog).

## VI – Verfasser / Initiator
- Kürzel: **[VI]**
- Rolle: Projektleiter, Entscheidungen und Priorisierung der nächsten Arbeiten.
- Nutzung:
  - `ProjectNotes.md` → offene Aufgaben und Prioritäten
  - `CHANGELOG.md` → abgeschlossene Arbeiten und wichtige Entscheidungen
  - Commit-Messages → optional mit `[VI]`, wenn eine persönliche Entscheidung markiert wird

## CA – Chat-Assistent in Xcode
- Kürzel: **[CA]**
- Nutzung: markiert in Notizen oder Commit-Messages Vorschläge und Festlegungen des Assistenten,
  die [VI] noch nicht ausdrücklich entschieden hat.

## Projekt – EulerZiegel
- Rahmen: Lern- und Forschungsprojekt für Swift, Algorithmik, Zahlentheorie und Performance.
- Korrektheit und nachvollziehbare Ergebnisse haben Vorrang vor Optimierungen.
- Zusatzvorschläge sparsam halten und Nebenpfade bewusst als Experimente kennzeichnen.
- Der Core bleibt unabhängig von CLI und GUI.
- Quellstruktur und Zuständigkeiten:
  - `Sources/Core/API`: öffentliche Core-Typen und Sucheinstieg.
  - `Sources/Core/Algorithms`: Suchwege je Verfahren (`Euclid`, `BruteForce`, `Gaussian`)
    mit verfahrensspezifischer Mathematik und Optionsachsen.
  - `Sources/Core/Search`: gemeinsame Suchwegbeschreibung, Auswahl, Bereichsverarbeitung und Hooks.
  - `Sources/Core/AddOns`: optionale Add-ons der Suchläufe.
  - `Sources/Core/Math`: verfahrensübergreifende Zahlentheorie, Tripel und mathematische Helfer.
  - `Sources/CLI` und `Sources/GUI`: jeweilige Bedienung und Darstellung.
  - `Sources/Configuration`: gemeinsames Profilformat und Darstellungshilfen für CLI/GUI (kein SQL).
  - `Sources/Storage`: SQLite-Ablage, Protokolle, Laufmetadaten und gemeinsame Such-/Prüfabläufe für CLI/GUI.
  - Zielstruktur [VI]: `Configuration` und `Storage` verwenden den Core unabhängig
    voneinander. CLI und GUI verbinden beide Bereiche.
  - `Profiles/`: JSON-Laufprofile für CLI, Tests und Experimente.
  - `Tests/UnitTests` (Target `EulerZiegelCoreTests`) und `Tests/PerformanceTests`
    (Target `EulerZiegelPerformanceTests`).
- `SearchDispatcher` wählt die Bereichsfunktion und bereitet sie vor; `RangeExecutor` verwaltet deren Ausführung ohne Kenntnis der Suchverfahren.
- Bestehende Suchstrategien müssen für denselben Suchvertrag vergleichbare Ergebnisse liefern.
- Performance nur in optimierten Builds mit reproduzierbaren Eingaben bewerten.
- Architektur: protokollorientiert im Core, Daten an der Grenze [VI]:
  - Core intern (Suchwege, Paarquellen, Filter/Strategien, Hooks, Add-ons): Protokolle und
    generische Typen; Fähigkeiten folgen aus Konformitäten, nicht aus Hand-Tabellen.
  - Hotpath: außen einmal zur Laufzeit wählen (`…Work`-Muster), innen konkrete Typen;
    keine geöffneten Existentials (`any`) in inneren Schleifen.
  - Öffentliche API (`EulerCore.Path`, Optionen, Suchvertrag): Daten, aus den Typen abgeleitet;
    Protokolle bleiben intern.
  - Suchweg-Wissen (Name, Fähigkeiten, Optionsachsen, Phasennamen) liegt im Suchweg-Typ;
    CLI/GUI unterscheiden nie nach Verfahren oder Modus.
  - Aufzählungen über Fälle als vollständiger `switch`, nicht als Wörterbuch.
  - Configuration (`AddOnCatalog`, Profil): beschreibende Tabellen für Anzeige und JSON.
  - Neuer Suchweg: Typ in `Core/Algorithms/<Verfahren>/` mit `SearchPath` und
    Fähigkeitsprotokollen, Eintrag in `SearchPaths.all`; SidePairs-Wege liefern
    eine `SidePairSource` an `SidePairTable.scan`.
  - Die Ablageprotokolle bleiben außerhalb des Core. Ausführungsparameter für
    Laufzeitvergleiche gehören zu den Laufdaten und ändern den Suchvertrag nicht.
- Doku-Kanon:
  - `AGENTS.md`: dauerhafte Arbeits-, Git- und Versionsregeln
  - `README.md`: Einstieg mit Projektzweck, Installation, Schnellstart und Verweisen
  - `docs/Anleitung.md`: Bedienung der App
  - `docs/Ergebnisablage.md`: Ablage, Fortsetzen, Prüfen und Schema der Datenbank
  - Manpage `eulerziegel(1)`: CLI-Optionen, erzeugt aus `CLIOptionTable` und `ManPage`
  - `docs/Profilformat.md`: JSON-Laufprofil mit Feldern, Defaults und Beispielen
  - `docs/CoreSchnittstelle.md`: Suchwege, Vertrag und asynchrone Schnittstelle des Core
  - `docs/Fortschritt.md`: Fortschrittsmeldung, Abstimmung und Laufzeitanalyse
  - `docs/Glossar.md`: Begriffe und verbindliche Benennungen
  - `docs/Projektkontext.md`: Gründe für Entwurfsentscheidungen und Kontext für neue Agenten
  - `docs/ProjectNotes.md`: offene Aufgaben und Prioritäten (oben Meilensteine, dann Backlog nach
    ABC mit Bereich je Eintrag, Ideen-Eingang, Zurückgestellt, unten Zielbild; keine Rückblicke)
  - `CHANGELOG.md`: abgeschlossene Arbeiten und Entscheidungen; je Version `## [x.y.z] - Datum`,
    darin flache deutsche Spiegelstriche, neueste oben (ältere Abschnitte bleiben unverändert)
  - `docs/Entwuerfe/`: ausführliche Ideen vor dem ersten Versuch. Die Priorität steht in den Projektnotizen.
  - `docs/Forschungslog.md`: datierte Kurzeinträge zu Experimenten, Messungen und mathematischen
    Beobachtungen, neueste oben
  - `docs/Experimente/`: ausführliche Auswertungen und Skripte, auf die das Forschungslog verweist
  - `docs/diagramme/README.md`: Einstieg zu den Mermaid-Diagrammen
  - `docs/diagramme/core/`: Core-Struktur, Suchwege, Add-ons, Hooks und innere Schleifen;
    betroffene Diagramme bei Änderungen an Suchwegen, Hooks oder Hotpath-Schritten mitziehen
    und mit `docs/diagramme/rendern.sh` als SVG rendern
  - `docs/diagramme/storage/`, `anwendung/`, `gui/`: Schema der Ablage, Zusammenspiel der
    Bereiche und Aufbau der GUI; bei Schemaänderungen bzw. neuen Typen mitziehen
  - `misc/Archiv/docs/`: lokal aufbewahrte historische Notizen und Recherchen

