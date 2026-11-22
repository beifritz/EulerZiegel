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

Algorithmus und Ausführungsmodus sind getrennt wählbar:

```sh
eulerziegel --end 1000 --algo euclid
eulerziegel --end 1000 --algo brute-force --filters parity,residues --workers 4 --range-size 250
eulerziegel --end 1000 --algo euclid --mode direct
eulerziegel --end 1000 --algo brute-force --mode direct --parity odd-stride
```

Standard: `--algo euclid --mode side-pairs`, keine Seitenpaarfilter, ein Worker,
Bereichsgröße 100.000 und CLI-Suchbereich `1...100`.

| Algorithmus | `direct` | `side-pairs` |
| --- | --- | --- |
| `euclid` | Ursprüngliche Tripelreferenz | MN-Seitenpaare mit scanC |
| `brute-force` | Direkte Kantenkombinationen | Brute-Force-Seitenpaare mit scanC |

`--parity none|odd-stride` gilt ausschließlich für direkte Brute Force;
Standard dort ist `odd-stride`. `--filters none|parity|residues|parity,residues`
gilt ausschließlich für Brute Force mit `side-pairs`. Unpassende ausdrücklich
angegebene Optionen werden abgelehnt, auch `--filters none`.
Die alten Argumente `--strategy` und `--generator` entfallen.

Nur `side-pairs` unterstützt mehrere Worker. `--workers` und `--range-size`
erwarten positive ganze Zahlen; direkte Referenzen verwenden die Bereichsgröße
nicht. Die Ausgabe nennt die Einstellungen und die Tripel-/Seitenpaaranzahl;
nur direkte Brute Force liefert keinen Count. Seitenpaare entstehen pro Lauf,
es gibt keinen dauerhaften Cache.

`--profile` darf nur mit `--all` kombiniert werden. `--all` zeigt alle Ziegel
statt der ersten drei. Ungültige Argumente oder Profile liefern Exitcode 2.

### GUI

Im Scheme `EulerZiegelApp` die App starten. Profilname, Start, Ende, Algorithmus
und Ausführung (Direkt/SidePairs) sind editierbar. Passende Paritäts- bzw.
Filteroptionen werden eingeblendet. Beim Wechsel in den direkten Modus wird die
Workerzahl auf 1 gesetzt; nicht verfügbare Filter werden zurückgesetzt.

**Profil laden…** und **Profil speichern…** verwenden dasselbe JSON-Format wie
die CLI. Workerzahl und Bereichsgröße bleiben beim Laden/Speichern erhalten;
Eingabefelder dafür gibt es noch nicht. Ladefehler erhalten die bisherigen Werte.

**Scan** startet die Suche; **Stop** bricht kooperativ ab und verwirft das Ergebnis.
Ein sofortiger Neustart bleibt gegen verspätete Abschlüsse geschützt. Während der
Suche sind Bearbeitung und Dateiaktionen gesperrt. Die Tabelle zeigt Kanten a/b/c,
ist numerisch über Spaltenköpfe sortierbar und behält die Sortierwahl beim nächsten
Lauf. Ein neuer Lauf leert die vorherigen Ergebnisse.
Die GUI startet mit Euklid/SidePairs und dem Bereich `1...1000`.

### Profilformat und Aufbau

Neue Profile verwenden **Version 3**, zum Beispiel:

```json
{
  "version": 3,
  "name": "Vergleich",
  "start": 1,
  "end": 1000,
  "algorithm": "brute-force",
  "mode": "side-pairs",
  "parity": "odd-stride",
  "filters": "parity,residues",
  "workers": 3,
  "rangeSize": 250
}
```

Pflichtfelder: `version`, `name`, `start`, `end`, `algorithm`, `mode`, `parity`.
Fehlende `filters`, `workers` und `rangeSize` erhalten `none`, 1 und 100.000.
`parity` wirkt nur bei direkter Brute Force. Der Core prüft Grenzen und erlaubte
Kombinationen; die Profilschicht prüft zusätzlich Format und Namen.

Altprofile werden beim Laden migriert, ohne die Datei zu ändern:

- Version 1: `euclid` → Euklid/SidePairs; `brute-force` → Brute Force/SidePairs,
  mit Paritätsfilter bei `odd-stride`.
- Version 2: `euclid` und `brute-force` bleiben direkte Referenzen; `side-pair`
  mit `mn` wird Euklid/SidePairs, mit `brute-force` entsprechend Brute Force/SidePairs.
  Filter, Grenzen und Parallelisierung bleiben erhalten.

Speichern schreibt Version 3. Historische Beispielprofile dürfen unverändert
bleiben. `Sources/Configuration` enthält Dateiformat und Dateiverwaltung und wird
von CLI, GUI und Tests geteilt; diese Quellen gehören nicht zum Core-Framework.

## Asynchrone Core-Schnittstelle

Ein primärer Einstieg nimmt eine unveränderliche, validierte Konfiguration an:

```swift
let configuration = try BrickSearchConfiguration(
    from: 1, to: 1000, algorithm: .euclid, mode: .sidePairs,
    workers: 3, rangeSize: 250
)
let result = try await EulerCore.search(configuration)
let bricks = result.bricks
```

Der Bereich gilt für alle drei Kanten. Die maximale Kante ist
`EulerCore.maximumEdge` (2.147.483.647). Ungültige Einstellungen werfen
`BrickSearchError` bereits bei Erstellung der Konfiguration; Abbruch wirft
`CancellationError`. Das Ergebnis umfasst Skalierungen, ist nach a/b/c sortiert
und wird vollständig im Speicher gesammelt. `tripletCount` zählt erzeugte
Tripel/Seitenpaare einschließlich Skalierungen; bei direkter Brute Force ist es `nil`.

`RangeResults` verwaltet intern Bereiche, begrenzte Parallelität und Abbruch.
Ein Worker ruft dieselbe Bereichsfunktion direkt auf, mehrere verwenden Tasks.
Die Vorbereitung erfolgt einmal pro Iterator bei erster Nachfrage. Teilbereiche
begrenzen nur die größte Kante; kleinere Partner beachten die globalen Grenzen.
Der Ablauf kennt weder MN-Parameter noch Seitentabellen.

**API-Umstellung:** Die bisherigen Async-Überladungen `runScanAsync` und
`runScanWithCountsAsync` sind durch `search(configuration)` ersetzt.
Synchrone Referenzaufrufe bleiben verfügbar. Der Core ist unabhängig von CLI,
GUI und dem externen Experiment-Package.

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
