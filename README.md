# EulerZiegel

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/bilder/ziegel-dunkel.png">
    <img src="docs/bilder/ziegel.png" alt="Durchsichtiger Euler-Ziegel 240 × 117 × 44 mit dem Holzmodell seiner Ecke: Kanten 240, 117, 44 und die Flächendiagonalen als Hypotenusen">
  </picture>
</p>

Ein Euler-Ziegel ist ein Quader, dessen Kanten und Flächendiagonalen alle ganzzahlig sind; der
kleinste misst 240 × 117 × 44. Ob auch die Raumdiagonale ganzzahlig sein kann (perfekter
Ziegel), ist bis heute offen.

EulerZiegel ist ein freies Forschungs‑ und Hobbyprojekt rund um Mathematik und Swift. Im
Mittelpunkt stehen Neugier, Experimente und das saubere Umsetzen von Ideen – ohne Produktdruck.

> **In English:** EulerZiegel searches for primitive Euler bricks (cuboids whose edges and
> face diagonals are all integers) with four independent methods – brute force, Euclid's
> formula, Gaussian integers and divisors of a squared edge – and compares them for correctness and speed. It is a macOS
> learning and research project in Swift with a command-line tool and a SwiftUI app sharing
> one JSON profile format. Build it with Xcode (schemes `EulerZiegelApp`, `EulerZiegelCLI`);
> documentation is in German. Licensed under the [BSD 3-Clause License](LICENSE).

## Ziele

- Freude an Mathematik und Programmierung verbinden: Euler-Ziegel auf Basis pythagoräischer
  Tripel rechnen und anschauen, als Spielwiese für Ansätze, Performance und Werkzeuge (Xcode,
  Swift, KI).
- Vollständige, nachvollziehbare Ergebnisse für klar begrenzte Suchbereiche auf dem eigenen
  Mac (derzeit routinemäßig bis 10 Mio., Kantengrenze `EulerCore.maximumEdge`).
- Verfahren vergleichen: Brute Force als unabhängige Referenz, Euklid, Gauß und das
  Teilerverfahren als schnelle Verfahren. Das Zielbild steht in den [Projektnotizen](docs/ProjectNotes.md).

## Verfahren

1. **Brute Force** prüft Kathetenpaare direkt, optional mit Paritäts- und Residuenfilter.
   Einfach, rechenintensiv, unabhängige Referenz.
2. **Euklid** erzeugt primitive Tripel über m/n (oder den Berggren-Baum), skaliert und
   kombiniert sie.
3. **Gauß** bestimmt die Partner jeder Kante aus ihrer Primfaktorzerlegung über Gaußsche
   Zahlen, ohne globale Vorbereitung.
4. **Teilerverfahren** geht von der Fläche mit der größten Kante aus, einem skalierten
   Kathetenpaar, und bestimmt die dritte Kante aus den Teilern eines Kantenquadrats
   ([Experiment](docs/Experimente/Teilerverfahren/README.md)).

Brute Force, Euklid und Gauß gibt es direkt und über Seitenpaare, das Teilerverfahren nur
direkt. Alle melden nur primitive Ziegel; Optionen
ändern den Weg, nie die Funde. Funde, Abdeckung und Prüfungen liegen auf Wunsch in einer
SQLite-Datenbank ([Ergebnisablage](docs/Ergebnisablage.md)).

## Ergebnis

Anzahl N(X) der primitiven Euler-Ziegel mit größter Kante a ≤ X:

| X | 10³ | 10⁴ | 10⁵ | 10⁶ | 10⁷ | 10⁸ | 10⁹ |
| --- | --- | --- | --- | --- | --- | --- | --- |
| N(X) | 5 | 19 | 65 | 242 | 704 | 1.884 | 4.631 |

Euklid SidePairs hat lückenlos bis 10⁹ gesucht, Gauß direkt dieselbe Reihe bis 10⁹ ohne
Abweichung nachgerechnet, Brute Force bis 10⁶. Bis zur Kantengrenze 3.037.000.499 findet Gauß
7.045 Ziegel (gegengeprüft bis 526,4 Mio.). Bis 10⁸ braucht Gauß direkt mit 10 Workern auf
einem MacBook Pro (M1 Pro, Release) etwa 10 s. Die App zeigt die Zählreihe doppelt
logarithmisch; sie wächst ungefähr wie √X:

<p align="center">
  <img src="docs/bilder/statistik.png" alt="Seite „Datenbank“, Bereich „Statistik“: Zählreihe N(X) bis 10⁹ mit Ausgleichskurven">
</p>

*Stand: App 0.53.5, Dezember 2026.*

## Installieren

Voraussetzungen: macOS 15 oder neuer; zum Bauen Xcode 26 oder neuer (Swift 6.2, unter anderem
für `#bundle` im Core).

Eine fertige App zum Herunterladen gibt es noch nicht. Sie wäre nur ad hoc signiert und nicht
notarisiert; macOS bietet für eine solche App aus dem Netz zuerst nur „In den Papierkorb legen“
an. EulerZiegel wird deshalb selbst gebaut, auf dem eigenen Mac entfällt diese Hürde.

Repository klonen und `EulerZiegel.xcodeproj` in Xcode öffnen. Zum Ausprobieren genügt das
Scheme `EulerZiegelApp` mit „Product → Run“. Für den Dauergebrauch das Scheme
`EulerZiegelApp (Release)` und „Any Mac“ wählen, über „Product → Archive“ archivieren und die
App aus dem Organizer exportieren. Die App enthält GUI, CLI und das gemeinsame Core-Framework
für Intel und Apple Silicon. Liegt sie in `/Applications`, richtet ein Aufruf die CLI als
`eulerziegel` samt Manpage und zsh-Vervollständigung ein, ohne Adminrechte; in der App tut
dasselbe „Befehlszeile einrichten…“ im Menü „EulerZiegel“:

```sh
/Applications/EulerZiegel.app/Contents/Helpers/eulerziegel --install
```

## Schnellstart CLI

```sh
eulerziegel --ranges 1-1000                               # Gauß direkt, ein Worker
eulerziegel --ranges 1-1000000 --algo euclid --tune      # Euklid, Worker und Pakete abgestimmt
eulerziegel --profile Profiles/CoreTests/Vergleich.json --all
eulerziegel --store ziegel.sqlite --ranges 1-10000000 --tune   # in der Datei ziegel.sqlite ablegen
eulerziegel --store ziegel.sqlite --series                     # Reihen mit Abdeckung und Prüfstand
eulerziegel --store ziegel.sqlite --check 1 --algo euclid    # Reihe 1 mit Euklid nachrechnen
eulerziegel --capabilities                               # Suchwege, Optionsachsen, Add-ons
```

Alle Optionen mit Standardwerten, Ausgabe, Pause (Ctrl-Z), Abbruch und Exitcodes beschreibt
`man eulerziegel`, kurz `eulerziegel --help`. Laufprofile im JSON-Format teilen CLI und App
([Profilformat](docs/Profilformat.md)).

## Schnellstart App

Die Seitenleiste wählt „Scan“, „Prüfung“ oder „Datenbank“ und darin die Bereiche; ⌘-Klick
nimmt weitere hinzu. Im Scan stellt „Profil“ Suchweg, Auswahl größter Kanten und Lauf ein, die
Kopfzeile „Lauf“ startet, pausiert und stoppt; die Ziegelliste füllt sich laufend, „Dimensionen“
zeigt den gewählten Ziegel als Schrägbild. Unten in der Seitenleiste öffnet oder legt man eine
Datenbank an; mit ihr rechnet ein Scan nur fehlende Bereiche, „Reihen“ zeigt den Bestand und
„Prüfen…“ rechnet eine Reihe mit einem anderen Verfahren nach. Alles Weitere steht in der
[Anleitung](docs/Anleitung.md).

## Weiterlesen

Die Doku ist auch ein Lerntagebuch: Sie hält fest, wie und warum Entscheidungen fallen. Wer
nur App oder CLI nutzen will, braucht dieses README, die Anleitung und `man eulerziegel`.

**Zum Benutzen**

- [Anleitung](docs/Anleitung.md): Bedienung der App.
- [Ergebnisablage](docs/Ergebnisablage.md): Reihen, Fortsetzen, Prüfen und Schema der Datenbank.
- [Profilformat](docs/Profilformat.md): JSON-Laufprofile.
- [Glossar](docs/Glossar.md): Begriffe und verbindliche Benennungen.

**Zum Mitdenken**

- [Prinzipien](docs/Prinzipien.md): Prinzipien für Code und App-Design und wie das Projekt sie einsetzt.
- [Projektkontext](docs/Projektkontext.md): Gründe für Entwurfsentscheidungen.
- [Core-Schnittstelle](docs/CoreSchnittstelle.md): Suchwege, Suchvertrag und asynchrone Schnittstelle.
- [Fortschritt](docs/Fortschritt.md): Fortschritt, Abstimmung und Laufzeitanalyse.
- [Experimente](docs/Experimente/README.md) und [Forschungslog](docs/Forschungslog.md):
  Messungen und Beobachtungen.
- [Diagramme](docs/diagramme/README.md): Aufbau von Core, Ablage, Anwendung und GUI.

## Entwicklung

Arbeitsregeln, Quellstruktur und Versionierung stehen in [AGENTS.md](AGENTS.md), offene Aufgaben
in den [Projektnotizen](docs/ProjectNotes.md), Änderungen im [Changelog](CHANGELOG.md).

- **Tests:** `EulerZiegelCoreTests` (Swift Testing) über das Scheme `EulerZiegelApp`.
- **Laufzeitmessungen:** Das Scheme `EulerZiegelPerformance` führt die XCTest-Messungen in
  Release ohne Code Coverage aus, mit einem Worker und einem Bereich je Suchweg
  (`MeasurementRange`); Vergleiche zwischen Suchwegen daher je Ziegel bzw. Kante. Eine Baseline
  lässt sich im Testbericht setzen; möglichst ohne andere rechenintensive Last messen.
- **Coverage:** Das Scheme `EulerZiegelCLI` aktiviert Code Coverage; der Test
  `CLI-Debug-Coverage` lädt `Profiles/CLI-Debug/Coverage.json` über die
  CLI-Argumentverarbeitung. Für Laufzeitvergleiche Coverage nicht verwenden.
- **Dev-Datenbank:** Die CLI- und App-Schemes setzen `EULERZIEGEL_STORE` auf `Daten/dev.sqlite`
  (nicht in git); CLI und App teilen sie.
- **Git-Stand:** den Git-Stand (`EulerCore.gitRevision`, z. B. `v0.2.2-119-gbd00f6dabe52-dirty`) schreibt
die Build-Phase „Build-Info“ des Core-Targets per `git describe --tags --always --dirty`
als `EZGitRevision` in das Info.plist des Frameworks. Dafür ist im Core-Target
`ENABLE_USER_SCRIPT_SANDBOXING` aus, weil das Skript `.git` lesen muss. Ohne Git bleibt
der Wert leer.

## Entstehung und Dank

Den Anstoß gab ein YouTube-Video von DorFuchs zu Euler-Ziegeln (etwa 2019). Das darin gezeigte
Python-Skript mit rund 20 Zeilen brauchte nach seiner Angabe für die Kanten bis 1.000 etwa
15 Minuten. Mit diesem Skript hat EulerZiegel angefangen; heute rechnet der Golden-Run denselben
Bereich im Debug-Build in wenigen Millisekunden. Danke an DorFuchs für die Anregung.

![Holzmodell einer Ecke des Ziegels 240 × 117 × 44 mit Bleistiftmaßen](docs/bilder/modell.jpg)

Eine Ecke des Ziegels 240 × 117 × 44 als Holzmodell: drei rechtwinklige Dreiecke, ihre
Hypotenusen sind die Flächendiagonalen 267, 244 und 125.

## Lizenz

BSD-3-Clause, siehe [LICENSE](LICENSE).
