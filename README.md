# EulerZiegel

Ein freies Forschungs‑ und Hobbyprojekt rund um Mathematik und Swift. Im Mittelpunkt stehen Neugier, Experimente und das saubere Umsetzen von Ideen – ohne Produktdruck.

## Warum dieses Projekt?

Ich verbinde meine Freude an Mathematik und Programmierung mit dem Entdecken. Ziel ist eine kompakte Swift‑Implementierung, die das Rechnen und Visualisieren von Euler‑Ziegeln (auf Basis pythagoräischer Tripel) ermöglicht – als Spielwiese für Ansätze, Performance und Tooling (Xcode, Swift, KI).

## Überblick

- Kommandozeile und einfache SwiftUI-Oberfläche mit gemeinsamen JSON-Laufprofilen.
- Trennung von Berechnung, Datenmodell und Darstellung.
- Iteratives Vorgehen: erst lauffähig, dann gezielt optimieren.

## Ziele

- Zunächst: Suche bis ca. 10.000 (schnell und nachvollziehbar).
- Später: sehr große Suchräume, Methoden vergleichen.
- Brute Force vs. optimierte Verfahren (primitive Tripel, Skalierung, Filter).

## Methoden (Kurzfassung)

1) Brute Force  
   Erzeugt alle relevanten Tripel/Dreikreise bis zur Grenze. Einfach, aber rechenintensiv.

2) Optimiert  
   Primitive Tripel identifizieren (z. B. über m–n / i–j), skalieren und kombinieren.  
   Speicherung/Lookup in `Array`/`Set` (später ggf. Core Data).

3) Offen für Alternativen  
   Weitere mathematische Ansätze sind willkommen. Ideen/Links gern als „Research“-Issue.

## Nutzung

CLI und GUI verwenden dasselbe Profilformat. Ein Beispiel liegt in
[Profiles/CoreTests/vergleich.json](Profiles/CoreTests/vergleich.json).

### CLI

Nach dem Build das CLI-Binary mit einem Profilpfad starten:

```sh
eulerziegel --profile Profiles/CoreTests/vergleich.json
eulerziegel --profile Profiles/CoreTests/vergleich.json --all
```

Die Beispiele setzen voraus, dass das Binary im Suchpfad liegt und das
Arbeitsverzeichnis der Projektordner ist. In Xcode unter
**Scheme → Run → Arguments** beispielsweise `--profile` und den absoluten
Pfad zu `Profiles/CoreTests/vergleich.json` eintragen. Relative Profilpfade beziehen sich
auf das Arbeitsverzeichnis des gestarteten Prozesses.

Die Verfahren lassen sich ausdrücklich auswählen:

```sh
eulerziegel --end 1000 --strategy euclid
eulerziegel --end 1000 --strategy brute-force --parity odd-stride
eulerziegel --end 1000 --strategy side-pair --generator mn --workers 4 --range-size 250
eulerziegel --end 1000 --strategy side-pair --generator brute-force --filters parity,residues --workers 4 --range-size 250
```

`euclid` verwendet die ursprüngliche Tripelsuche, `brute-force` direkte
Kantenkombinationen. Diese Referenzen erlauben derzeit nur einen Worker;
`range-size` wird dort nicht verwendet. `side-pair` erzeugt Seitenpaare mit
`mn` oder `brute-force` und kombiniert sie anschließend mit `scanC`.
`--parity none|odd-stride` gilt nur für direkte Brute Force. `--filters`
(`none`, `parity`, `residues`, `parity,residues`) gilt ausschließlich für den
Brute-Force-Seitenpaargenerator. Unpassende Optionen werden abgelehnt.

Standard: `side-pair`, Generator `mn`, keine Filter, ein Worker, Bereichsgröße
100.000 und Suchbereich `1...100`. `--workers` und `--range-size` erwarten
positive ganze Zahlen. Die Ausgabe nennt Verfahren, Workerzahl und Bereichsgröße.
Counts werden für Euklid und beide Seitenpaargeneratoren ausgegeben; direkte
Brute Force liefert keine Tripelanzahl.

`--profile` darf mit keinem Suchargument kombiniert werden; nur `--all` ist
zusätzlich erlaubt und zeigt alle Ziegel statt der ersten drei. Ungültige
Argumente oder Profile liefern eine Fehlermeldung und Exitcode 2.

### GUI

Im Scheme `EulerZiegelApp` die App starten:

1. **Profil laden…** öffnet eine JSON-Datei, zum Beispiel `Profiles/CoreTests/vergleich.json`.
2. Profilname, Start, Ende und Verfahren bearbeiten. Parität wirkt nur bei
   direkter Brute Force. SidePair bietet Generatorwahl und beim Brute-Force-
   Generator zusätzlich Paritäts-/Residuenfilter. Der Wechsel zu einer Referenz
   setzt die Workerzahl auf 1 und entfernt Seitenpaarfilter.
3. **Profil speichern…** schreibt die aktuellen Einstellungen als JSON in
   eine gewählte Datei, die anschließend auch die CLI laden kann.
4. **Scan** sucht mit den sichtbaren Einstellungen; während der Suche sind
   Bearbeitung und Dateiaktionen gesperrt.
5. Die Ergebnistabelle zeigt alle gefundenen Ziegel mit den Kanten **a, b, c**.
   Spaltenköpfe sortieren numerisch auf- oder absteigend. Standard ist a/b/c
   aufsteigend; die gewählte Sortierung bleibt beim nächsten Lauf erhalten.
   Ein neuer Suchlauf leert die vorherige Tabelle.

Die GUI startet mit SidePair/MN und dem Bereich `1...1000`. Fehler beim Laden
ersetzen die bisherigen Einstellungen nicht. **Stop** bricht die Berechnung kooperativ ab und verwirft das Ergebnis.
Ein neuer Lauf kann sofort gestartet werden; verspätete Abschlüsse des alten
Laufs verändern dessen Anzeige nicht. Endwerte oberhalb von
`EulerCore.maximumEdge` werden vor dem Suchstart abgelehnt.

### Profilformat und Aufbau

Neue Profile verwenden **Version 2**. Pflichtfelder bleiben `version`, `name`,
`start`, `end`, `strategy` und `parity`. Verfahren: `euclid`, `brute-force`,
`side-pair`. Die zusätzlichen Felder heißen `generator` (`mn` als Standard),
`filters` (`none` als Standard), `workers` (1) und `rangeSize` (100.000).
Filter werden als String gespeichert, etwa `"parity,residues"`.
`parity` wird nur für direkte Brute Force ausgewertet. Generator/Filter müssen
zum Verfahren passen; Referenzen erlauben nur einen Worker. Namen dürfen nicht
leer sein, Start muss positiv und Ende mindestens so groß wie Start sein.

Version-1-Profile werden beim Laden auf die zuletzt verwendete Ausführung
migriert: `euclid` → SidePair/MN, `brute-force` → SidePair/Brute-Force mit
Paritätsfilter bei `odd-stride`. Grenzen, Workerzahl und Bereichsgröße bleiben
erhalten. Speichern schreibt Version 2; die Quelldatei wird beim Laden nicht
verändert. GUI und CLI verwenden dieselbe Übersetzung. Die GUI erhält Workerzahl
und Bereichsgröße beim Laden/Speichern, bietet dafür noch keine Eingabefelder.

`Sources/Configuration` enthält `RunProfile` und `RunProfileStore`.
Diese Quellen werden gemeinsam von CLI, GUI und Tests verwendet, gehören
aber nicht zum Core-Framework. Der Core erhält die Werte über seine
unveränderte API. Die Profil- und Integrationstests liegen im bestehenden
Testtarget `EulerZiegelCoreTests` und laufen über das Scheme `EulerZiegelCore`.

## Asynchrone Core-Schnittstelle

Die geprüfte Seitenpaarsuche liegt jetzt intern unter `Sources/Core/CoreImpl`;
die öffentliche Schnittstelle bleibt `EulerCore`. CLI und GUI verwenden die
asynchrone Suche mit der Parallelisierung aus dem Profil.
Das Framework ist eigenständig; das externe MathCore-Package und der
Experimentpfad werden zum Bauen nicht mehr benötigt.
Beispiel mit Parallelisierung:

```swift
let parallel = try BrickScanParallelConfiguration(
    rangeSize: 250, maximumConcurrentTasks: 3
)
let bricks = try await EulerCore.runScanAsync(
    from: 1, to: 1000, algorithm: .sidePair(generator: .mn), parallel: parallel
)
```

Ohne `parallel` läuft die Suche seriell. Alle drei Kanten müssen im angegebenen
Bereich liegen; die obere Grenze ist `EulerCore.maximumEdge` (2.147.483.647).
Ungültige Grenzen werfen `BrickSearchError`, Task-Abbruch wirft
`CancellationError`. Das Ergebnis umfasst auch Skalierungen und wird vollständig
als sortiertes Array gesammelt. Die neue Schnittstelle liefert keine Tripelanzahl;
`runScanWithCountsAsync(algorithm:)` liefert zusätzlich die Tripel-/Seitenpaaranzahl
bei Euklid und SidePair (nur direkte Brute Force liefert `nil`).
Die bisherigen Async-Aufrufe mit `strategy:` bleiben als Kompatibilitäts-API
für die frühere Seitenpaarzuordnung erhalten; neue Aufrufer nutzen `algorithm:`. Die bisherige synchrone API bleibt verfügbar.
Die CLI lehnt Endwerte oberhalb der MathCore-Grenze mit Exitcode 2 ab.

## Projektziele

- Mathematisches Interesse: Arbeit mit pythagoräischen Tripeln und dem Euler‑Ziegel.  
- Lernen von Softwareentwicklung & Projektmanagement mit Swift/Xcode.  
- Sauberer Umgang mit Dokumentation (Markdown), Git und Versionierung.  
- Experimentelles Forschungsprojekt – Fokus auf den Lernprozess, nicht auf ein Produkt.

## Richtlinien & Begriffe
- Verbindliche Projektrichtlinien: siehe [AGENTS.md](AGENTS.md)
- Begriffe/Namenskanon: siehe [Glossar](docs/Glossar.md)
- Aktueller Arbeitsstand und nächste Schritte: siehe [ProjectNotes](docs/ProjectNotes.md)
- Bisherige Änderungen und Entscheidungen: siehe [Changelog](CHANGELOG.md)
