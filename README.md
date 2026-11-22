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
[docs/vergleich.json](docs/vergleich.json).

### CLI

Nach dem Build das CLI-Binary mit einem Profilpfad starten:

```sh
eulerziegel --profile docs/vergleich.json
eulerziegel --profile docs/vergleich.json --all
```

Die Beispiele setzen voraus, dass das Binary im Suchpfad liegt und das
Arbeitsverzeichnis der Projektordner mit `docs` ist. In Xcode unter
**Scheme → Run → Arguments** beispielsweise `--profile` und den absoluten
Pfad zu `docs/vergleich.json` eintragen. Relative Profilpfade beziehen sich
auf das Arbeitsverzeichnis des gestarteten Prozesses.

Die bisherigen Einzelargumente bleiben verfügbar:

```sh
eulerziegel --start 1 --end 1000 --strategy brute-force --parity odd-stride
```

`--profile` darf nicht mit `--start`, `--end`, `--strategy` oder `--parity`
kombiniert werden. `--all` ist unabhängig davon und zeigt alle Ziegel statt
der ersten drei. Ungültige Argumente oder Profile liefern eine Fehlermeldung
und Exitcode 2. Ohne Argumente bleibt der CLI-Standardbereich `1...100`.

### GUI

Im Scheme `EulerZiegelApp` die App starten:

1. **Profil laden…** öffnet eine JSON-Datei, zum Beispiel `docs/vergleich.json`.
2. Profilname, Start, Ende und Verfahren bearbeiten. Parität wirkt nur bei
   Brute Force und ist bei Euklid deaktiviert.
3. **Profil speichern…** schreibt die aktuellen Einstellungen als JSON in
   eine gewählte Datei, die anschließend auch die CLI laden kann.
4. **Scan** sucht mit den sichtbaren Einstellungen; während der Suche sind
   Bearbeitung und Dateiaktionen gesperrt.
5. Die Ergebnistabelle zeigt alle gefundenen Ziegel mit den Kanten **a, b, c**.
   Spaltenköpfe sortieren numerisch auf- oder absteigend. Standard ist a/b/c
   aufsteigend; die gewählte Sortierung bleibt beim nächsten Lauf erhalten.
   Ein neuer Suchlauf leert die vorherige Tabelle.

Die GUI startet mit Euklid und dem Bereich `1...1000`. Fehler beim Laden
ersetzen die bisherigen Einstellungen nicht. **Stop** bricht die Berechnung kooperativ ab und verwirft das Ergebnis.
Ein neuer Lauf kann sofort gestartet werden; verspätete Abschlüsse des alten
Laufs verändern dessen Anzeige nicht. Endwerte oberhalb von
`EulerCore.maximumEdge` werden vor dem Suchstart abgelehnt.

### Profilformat und Aufbau

Version 1 benötigt alle sechs Felder des Beispiels: `version`, `name`,
`start`, `end`, `strategy` und `parity`. Der Name darf nicht leer sein;
Start muss positiv und Ende mindestens so groß wie Start sein.
Erlaubte Verfahren: `euclid`, `brute-force`; Parität: `none`, `odd-stride`.
Optional sind `workers` und `rangeSize`: positive ganze Zahlen für maximale
Workerzahl und Anzahl größter Kanten pro Bereich. Fehlen sie in älteren
Profilen, gelten 1 Worker und 100.000 Kanten pro Bereich. Explizit ungültige
Werte werden abgelehnt. CLI und GUI verwenden diese Einstellungen; die GUI
erhält sie beim Laden/Speichern, bietet dafür aber noch keine Eingabefelder.
Die Formatversion bleibt 1 und ist unabhängig von der App-Version.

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
    from: 1, to: 1000, strategy: .euclid, parallel: parallel
)
```

Ohne `parallel` läuft die Suche seriell. Alle drei Kanten müssen im angegebenen
Bereich liegen; die obere Grenze ist `EulerCore.maximumEdge` (2.147.483.647).
Ungültige Grenzen werfen `BrickSearchError`, Task-Abbruch wirft
`CancellationError`. Das Ergebnis umfasst auch Skalierungen und wird vollständig
als sortiertes Array gesammelt. Die neue Schnittstelle liefert keine Tripelanzahl;
`runScanWithCountsAsync` liefert zusätzlich die Tripelanzahl bei Euklid
(bei Brute Force weiterhin `nil`). Die bisherige synchrone API bleibt verfügbar.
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
