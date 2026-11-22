# ProjectNotes

> Die verbindlichen Arbeits-, Git- und Versionsregeln stehen in der
> `AGENTS.md` im Projekt-Root.

## Zielbild [VI] – 15.11.2026

- Persönliche Neugier und Lernen stehen im Mittelpunkt; praktischer Nutzen oder
  wissenschaftliche Neuheit werden nicht vorausgesetzt. Der eigene Mac mit
  16 GB RAM bildet den Rahmen; Rechenzentrum und Zahlenrekorde sind kein Ziel.
- Zunächst verlässliche, nachvollziehbare Algorithmen und vollständige Daten für
  klar definierte Suchbereiche schaffen; darauf die GUI als Werkzeug zum
  Erkunden aufbauen. Die CLI bleibt Vergleichs- und Kontrollwerkzeug.
- Vor allem primitive Euler-Ziegel betrachten; Skalierungen getrennt behandeln.
  Formen und Kantenverhältnisse vergleichen sowie nach Kanten, Volumen oder
  ungerader Kante der primitiven Form sortieren. Die Raumdiagonale ist eine
  optionale Eigenschaft, keine Voraussetzung für interessante Ziegel.
- `P(X)` untersuchen: Anzahl primitiver Ziegel mit größter Kante höchstens `X`.
  Exakte Zählwerte sammeln, Wachstum erkunden und obere bzw. untere Schranken
  suchen; Beobachtung, Vermutung und Beweis ausdrücklich unterscheiden.
- SwiftUI schrittweise an den eigenen Daten lernen: zuerst eine nach `a`, `b`,
  `c` sortierbare Ergebnistabelle, danach Primitivfilter und Ziegeldetails;
  später bei Bedarf Formvergleiche und Zählkurven. Weitere Ansichten ergeben
  sich aus der Nutzung, die vollständige GUI wird nicht vorab festgelegt.

## Aktueller Stand: gemeinsame Suchkonfiguration und KISS [VI]

Algorithmus (`euclid`/`brute-force`) und Modus (`direct`/`side-pairs`) sind getrennt.
Standard ist Euklid/SidePairs. CLI und GUI verwenden `BrickSearchConfiguration`
und `EulerCore.search`, einschließlich Counts. Grenzen, Defaults und gültige
Kombinationen liegen im Core. Profile verwenden ausschließlich das aktuelle
JSON-Format ohne Versionierung oder Migration. Alle sieben hinterlegten Profile
sind angepasst; Suchwerte und Dateipfade bleiben erhalten.

Brute Force in beiden Modi und Euklid/MN im SidePairs-Modus verwenden `filters` mit `none`,
`parity`, `residues` oder `parity,residues`. Das separate Paritätsfeld entfällt;
Neue Läufe starten ohne Filter.
MN prüft die skalierten Seitenpaare; bei korrekter Erzeugung bleiben alle erhalten.
Die direkte Suche verwendet jetzt ebenfalls die robuste exakte Quadratprüfung
und schaltet ihren Modulo-16-Vorfilter nur mit `residues` ein.

Die von [VI] angenommenen KISS-Punkte sind umgesetzt:

- Ein primärer Async-Einstieg; alte Async-Strategieadapter entfernt und alle
  Projektaufrufer migriert. Die Referenzscanner bleiben intern verfügbar; öffentliche Läufe verwenden
  denselben Einstieg mit dem Modus direct.
- Gemeinsame fachliche Konfiguration statt interner und öffentlicher Duplikate.
  Profilname und JSON-Verarbeitung bleiben außerhalb des Core.
- Gemeinsame Bereichsverarbeitung ohne Vererbung: `RangeResults` verwaltet
  Workergrenze, Task-Abbruch und Ergebnisgruppen. Eine übergebene Funktion
  berechnet den Bereich; ein Worker ruft sie direkt auf. Vorbereitung einmal
  pro Iterator, erst bei Nachfrage. Keine MN-/SidePair-Typen im Ablauf.
- Teilbereiche begrenzen nur die größte Kante; kleinere Partner beachten die
  globalen Grenzen. MN und Brute Force nutzen denselben SidePair/scanC-Weg.
- Enums und Funktionen statt Plugin-Registrierung oder Klassenhierarchie.
  Unabhängige direkte Referenzen bleiben als Korrektheitskontrolle erhalten.
- `EulerBrick` und doppelte Generator-/Filter-/Parallel-/Fehlertypen entfernt;
  kein Umkopieren des Ergebnisarrays. Gemeinsame Brick-Sortierung und ggT,
  Triplet-Eigenschaften beim Typ statt in der Fassade.

Core-Build und alle 137 Tests bestanden, einschließlich aller vier Wege,
Filter, Profil-Dateirundläufe, Bereichsgrenzen, Parallelisierung und Abbruch.
Die neue GUI-Auswahl ist noch nicht interaktiv geprüft. Keine großen Benchmarks.

Mathematische Helfer sind in `MathHelpers` gebündelt: `integerSquareRoot`
korrigiert in beide Richtungen ohne Überlauf; `isSquare` prüft darauf aufbauend
exakt und ohne implizite Filter. SidePair und direkte Brute Force nutzen diese
Funktionen. Die getrennte Quadratprüfung `isPerfectSquare` entfällt; optionale
Paritäts-/Modulo-16-Prüfungen liegen ebenfalls bei den mathematischen Helfern.
`residueGate` mit weiteren Moduli bleibt als interner mathematischer Helfer verfügbar.

## Offene Aufgaben

### Core-Bereinigung abgeschlossen [VI]

- `primitivePairs` nutzt `EuclidTripletGenerator` und dessen `EuclidParameters`;
  eigene m/n-Schleife, Primitivprüfung und Formelduplikate entfallen.
  Die enge `primitiveMaxM`-Grenze bleibt erhalten. Ziegelbildung in
  EuclidBrickScanner und SidePairSearch bleibt getrennt; direkte Brute Force
  ist weiterhin unabhängig von der MN-Erzeugung.
- Redundante Bereichsprüfungen nach bereits beidseitig begrenzter Tripelerzeugung
  entfernt. Der interne Vertrag „mindestens eine Kathete im Bereich“ bleibt
  unverändert und separat getestet.
- Öffentliche synchrone Fassaden, `BrickSearchStrategy`, `isSameParity` und das
  wirkungslose `Triplet.normalized` entfernt. CLI und GUI nutzen bereits
  `EulerCore.search`; Tests greifen direkt auf interne Referenzscanner zu.
- Parameter, Generator, Triplet und MathHelpers sind interne Implementierung
  unter CoreImpl. Öffentlich bleiben Suche, Konfiguration, Ergebnis, Brick und
  die zugehörigen Auswahl-/Fehlertypen. Dies ist eine bewusste API-Verkleinerung.
- Die unterschiedlichen Ergebnisverträge (optionaler Gesamtcount, fester
  Seitenpaarcount, zusätzliche Bereichsgrenzen) bleiben bestehen.

### 1. CLI und GUI weiterentwickeln

Priorität: hoch; aktueller Schwerpunkt.

- Sortierbare Ergebnistabelle für a/b/c umgesetzt und gegen die unabhängige
  Core-Referenz geprüft. Als Nächstes Primitivfilter und Ziegeldetails planen.
- Den bestehenden Core vorerst für GUI-Anforderungen und Fehlerkorrekturen
  anpassen; eine algorithmische Erweiterung separat prüfen (siehe unten).

### 2. Eigenständiges Core-Framework

Aktueller Stand: Implementierung aus Experiment-Commit `ac80aa4` nach
`CoreImpl/SidePairSearch.swift` übernommen, ausschließlich interne Typen.
Alle 16 bisherigen Package-Tests liegen jetzt im Framework-Testtarget.
`EulerCore` verwendet keine MathCore-Imports mehr; öffentliche API unverändert.
Abgeschlossen am 22.11.2026: [VI] hat die Package- und Produktzuordnung in
Xcode entfernt. Anschließender Build und alle 87 Framework-/Profiltests
bestanden. Das Framework benötigt das Experiment nicht mehr.
GUI-Etappe abgeschlossen: asynchrone serielle Suche mit weitergereichtem
Task-Abbruch und Laufkennung gegen verspätete Abschlüsse. Alle 93 Tests und
App-Build erfolgreich. Ergebnistabelle ebenfalls umgesetzt: numerische Sortierung nach a/b/c,
stabile Zeilenidentität und Ergebnisvergleich; alle 94 Tests bestanden.

#### Historischer Übergabeverlauf

Vereinbarter Übergabeweg [VI] – 21.11.2026; erste Core-Anbindung abgeschlossen.

Stand 22.11.2026: Lokales Package eingebunden. `EulerCore.runScanAsync`
liefert sortierte `[Brick]`; optionale `BrickScanParallelConfiguration`
steuert Bereichsgröße und Workerzahl. `EulerCore.maximumEdge` stammt direkt
aus MathCore. Eigene Konfigurations- und Fehlertypen vermeiden einen nötigen
MathCore-Import bei Aufrufern. Xcode-Build und alle 70 Core-/Profil-Testfälle
erfolgreich. CLI, GUI und synchrone Suche einschließlich Counts unverändert.

Weitere Etappe abgeschlossen: MathCore zählt Seitenpaare im selben Lauf;
`runScanWithCountsAsync` übernimmt die Anzahl für Euklid, Brute Force bleibt
bei `nil`. CLI nutzt die neue serielle asynchrone Suche. 16 Package-Tests und
71 Core-/Profiltests sowie CLI-Kontrollläufe erfolgreich.
Nächste Etappe: GUI auf asynchrone Suche umstellen und Abbruch weiterreichen. Die folgende Chronik enthält
auch inzwischen erledigte Schritte der Übergabe.

#### Wiedereinstieg nach der Nutzungslimit-Pause – 21.11.2026

Aktualisierung 22.11.2026: Pause durch [VI] beendet. Experiment bis Commit
`645654d` geprüft; alle 15 Package-Tests unabhängig erfolgreich ausgeführt
(`swift test`, Debug, Build/Cache unter `/tmp`). Die folgenden Angaben vom
21.11. beschreiben den damaligen Übergabestand.

- Aktuell `SearchConfiguration.maximumEdge = Int(Int32.max)` = 2.147.483.647:
  zwei Kantenquadrate passen in Int64; für drei Kantenquadrate bei Bedarf
  UInt64 verwenden. Die MN-Grenzberechnung bleibt innerhalb von Int64.
- Ein Worker berechnet Bereiche jetzt direkt im aufrufenden Task; Tests
  bestätigen Ergebnisgleichheit, Abbruch und vorzeitiges Iterationsende.
- Integrationsvorbereitung: Die verfügbaren Xcode-Werkzeuge können keine lokale
  Package-Abhängigkeit hinzufügen. In Xcode den oben genannten MathCore-Ordner
  als lokales Package hinzufügen und Produkt `MathCore` dem Target
  `EulerZiegelCore` zuordnen; danach Adapter implementieren.
- Kompatibilität konkret: MathCore liefert bisher keine Tripelanzahl;
  `runScanWithCounts` darf diese nicht stillschweigend verlieren oder einen
  zweiten teuren Suchlauf auslösen. Bestehende synchrone Referenz vorerst
  erhalten und neue asynchrone Suche separat anbinden. Profilgrenzen später
  zentral von MathCore ableiten. `Brick.volume: Int` ist für große Kanten
  nicht überlaufsicher und darf nicht ungeprüft für deren Anzeige dienen.

- [VI]: Bei nur noch 1 % des 5h-Limits Arbeit pausiert; nächste Runde mit
  erneuertem Budget fortsetzen. Jetzt ausschließlich Dokumentation sichern.
- Package-Pfad: `/Users/<user>/Developer/Experimente/EulerZiegel-MN-Array/MathCore`.
  Geprüfter Experiment-Commit: `b81cf5968ca9caf25a675ced0eac09ca543b3dfa`
  (`Refine MathCore memory and generator bounds`).
- Quelltextprüfung durch [CA]: gemeinsamer SidePairs/scanC-Weg, globaler
  Kantenvertrag, begrenzte Parallelität, kooperativer Abbruch und exakt
  korrigierte Quadratprüfung vorhanden. Öffentliche Einstiegspunkte:
  `search`, `searchRanges`, `searchParallel`; Konfiguration über
  `SearchConfiguration` und `ParallelConfiguration`.
- Nachbesserungen geprüft: verbrauchte Ergebnisgruppen werden vor der nächsten
  Berechnung und beim abschließenden Abruf freigegeben; engere m-Grenze durch
  ganzzahlig korrigierte Wurzeln abgesichert; Paarreserve auf eine Million
  begrenzt. Zwei gezielte Tests ergänzt. Tests hier nicht erneut ausgeführt;
  ein erfolgreicher Testlauf wurde von [CA] nicht unabhängig bestätigt.
- Unterstützte maximale Kante: 1.753.413.056 auf 64-Bit-Plattformen.
  Primitive-Auswahl bleibt offen (ggT aller drei Kanten = 1); aktuell auch
  Skalierungen. Historische Messwerte gelten nicht ungeprüft für das Package.
- Nächste Schritte: Git-Stand und Package-Tests prüfen, lokale Abhängigkeit
  einbinden, über `EulerCore` anschließen. Counts, Profiloptionen und bisherige
  synchrone APIs vor Anpassung abgleichen; keinen blockierenden Async-Adapter
  einführen. Anschließend CLI/GUI einschließlich echtem Abbruch anbinden und
  Core-/Profiltests sowie kleine Ergebnisvergleiche ausführen.
- Hier bisher keine MathCore-Codeintegration vorgenommen. Keine großen
  Benchmarks nötig; kein Push ohne Auftrag. Dokumentationsstand vor einem
  späteren Commit mit `git status` prüfen.

#### Übergabeanforderungen und Integrationsweg

- Der Agent im separaten Projekt `EulerZiegel-MN-Array` bereitet das Swift-Package
  `MathCore` vor. Zuerst öffentliche Schnittstelle und Package-Struktur abstimmen.
  Messstände und `MESSUNGEN.md` bleiben als Referenz erhalten.
- m/n und Brute Force erzeugen gemeinsame `SidePairs`; ScanC bildet daraus
  eindeutige Ziegel mit `a > b > c`, einschließlich Skalierungen.
- Globale Kantengrenzen `start...end` gelten für alle drei Kanten. Parallele
  Teilbereiche begrenzen nur die größte Kante; kleinere Partner dürfen unter
  der Teilbereichsgrenze liegen, aber nicht unter `start`. Das Experiment mit
  nur einer Obergrenze entspricht `start = 1`.
- Serielle und parallele Suche mit gleichen Ergebnissen; Bereichsgröße und
  maximale Anzahl aktiver Aufgaben konfigurierbar. Swift Concurrency ohne
  Combine, kooperativer Abbruch auch während der Berechnung.
- Ergebnisse gesammelt für kleine Läufe und bereichsweise für große Läufe
  bereitstellen; Reihenfolge und Speicherverhalten der Ausgabe dokumentieren.
  CLI, GUI, CSV-Export und Konsolenausgabe bleiben außerhalb des Packages.
- Zahlenbereich und Eingabefehler dokumentieren; Quadratprüfungen mit exakter
  Integer-Arithmetik absichern. Swift-Testing-Tests für Erzeuger, ScanC,
  Grenzen, Parallelität und Abbruch; unabhängige direkte Referenz für kleine Läufe.
- Übergabe: `Package.swift`, Quellen, Tests, kurze Integrationsanleitung,
  Aufrufbeispiele und geprüfter Commit; keine fest eingebauten absoluten Pfade.
- Hier anschließend als lokale Package-Abhängigkeit einbinden. `EulerCore`
  zunächst als Übergangsfassade erhalten; bestehende APIs, Counts und
  Profiloptionen auf Kompatibilität prüfen. Asynchrone Aufrufe und echten
  GUI-Abbruch anschließen, ohne asynchrone Arbeit synchron zu blockieren.
- Vor Ablösung der bisherigen Implementierung vorhandene Core-/Profiltests
  und Ergebnisvergleiche ausführen. Große Benchmarks nur bei konkretem Bedarf;
  GPU-/NPU-Ideen bleiben zurückgestellt.

### 3. Spätere Performance-Untersuchungen

Priorität: niedrig; derzeit für die Weiterentwicklung nicht erforderlich.

- Allokationen und Speicherverhalten von `EuclidBrickScanner` mit Instruments
  untersuchen.
- Optimierungen wie `@inlinable` erst anhand eines gemessenen Engpasses
  vornehmen.
- Branchless-Optimierungen im Hotpath als Experiment prüfen, insbesondere in
  `residueGate(_:)`: redundante Modulo-4-Prüfung entfernen und Bitmasken für
  erlaubte Quadrat-Reste vergleichen. Nützliche frühe Abbrüche beibehalten;
  Ergebnisgleichheit prüfen und die gesamte Suche mit reproduzierbaren
  Eingaben im Release-Build messen.
