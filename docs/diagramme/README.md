# Diagramme

Die Links führen zu den gerenderten SVGs, „Quelle“ zur Mermaid-Datei. Lokal zeigt [index.html](index.html) alle Diagramme als Kacheln im Browser; GitHub stellt HTML nur als Quelltext dar.

## Core

- [Übersicht](core/Uebersicht.svg) ([Quelle](core/Uebersicht.mmd)) – öffentliche API, Vorbereitung, Bereichsausführung und Ergebnis.
- [Suchwege](core/Suchwege.svg) ([Quelle](core/Suchwege.mmd)) – die sieben registrierten Wege, ihre Optionen und gemeinsamen Bausteine.
- [Hooks und Add-ons](core/Hooks.svg) ([Quelle](core/Hooks.mmd)) – Auswahl der Worker-Variante und Einhängepunkte.
- [SidePairs](core/SidePairs.svg) ([Quelle](core/SidePairs.mmd)) – Paarquellen und gemeinsame Tabellenschleife.
- [Gauß direkt](core/GaussDirekt.svg) ([Quelle](core/GaussDirekt.mmd)) – Partnerpuffer und paarweise Prüfung je größter Kante.

Beide Schleifendiagramme verwenden dieselbe Prüfung der dritten Flächendiagonale
über `Side.perfectFaceDiagonal`. Das SidePairs-Diagramm zeigt die Quadratprüfung
im Detail.

## Anwendung

- [Übersicht](anwendung/Uebersicht.svg) ([Quelle](anwendung/Uebersicht.mmd)) – Bereiche Core, Configuration, Storage, CLI und GUI mit ihren Abhängigkeiten; Configuration und Storage kennen einander nicht.

## Storage

- [Schema](storage/Schema.svg) ([Quelle](storage/Schema.mmd)) – Tabellen der SQLite-Ablage (Schemaversion 10) mit Schlüsseln und Beziehungen.

## GUI

- [Aufbau](gui/Aufbau.svg) ([Quelle](gui/Aufbau.mmd)) – Seitenleiste mit Scan, Prüfung und Datenbank, Bereiche und ViewModels.

## Rendern

`docs/diagramme/rendern.sh` rendert die Diagramme unter `*/` mit der gemeinsamen
Legende (`legend.mmd`) und dem Stil (`mermaid.json`, `mermaid.css`) als SVG neben
die `.mmd`-Datei. Die SVGs liegen in git. Voraussetzung ist die Mermaid CLI (`mmdc`).

- `rendern.sh` rendert nur fehlende oder veraltete SVGs, parallel.
- `rendern.sh -f [Datei.mmd …]` rendert alle oder die genannten Diagramme neu.
- `rendern.sh -c` prüft nur und endet mit Exit 1, wenn eine SVG veraltet ist.

Jede SVG endet mit einem Kommentar `eingaben: <Hash>` über Diagramm, Legende,
Konfiguration, Stil und Skript. Daran erkennt das Skript veraltete SVGs auch nach einem
`git checkout`. mmdc rendert reproduzierbar, unveränderte Diagramme ergeben
keinen Diff.

Die SVGs folgen der Systemdarstellung: Im Dunkelmodus invertiert ein Stil, den
`rendern.sh` an jede SVG anhängt, die Farben und dreht den Farbton zurück, sodass die
Rollenfarben erkennbar bleiben. Weil die SVGs `color-scheme` angeben, dunkeln Browser wie
Safari sie nicht zusätzlich nach eigener Heuristik ab; alle Diagramme erscheinen gleich.

### SVGs in git

- Die SVGs sind erzeugt. Sie werden nie von Hand bearbeitet.
- `.gitattributes` markiert sie als erzeugt und ohne Textdiff.
- Bei einem Merge-Konflikt zuerst die `.mmd` zusammenführen, dann `rendern.sh` ausführen.
- Der Pre-commit-Hook `.githooks/pre-commit` ruft `rendern.sh -c` auf, sobald Dateien
  unter `docs/diagramme/` gestagt sind. Aktivieren je Klon:
  `git config core.hooksPath .githooks`.

Später andocken: Die App übernimmt die SVGs per Build-Schritt in ihre Ressourcen.
Nativ fehlen Texte in `foreignObject`, deshalb dann PDF (`mmdc --pdfFit`) oder
`htmlLabels: false`.

### Rollen und Legende

Das ER-Diagramm `storage/Schema.mmd` hat keine Rollen und keine Legende; seine
Beziehungen stehen als `Kind }o--|| Eltern`, weil das Skript `o{` als Raute deuten würde.

Jedes Diagramm weist seinen Knoten am Dateiende Rollen zu, z. B.
`class Store,Coverage storage`. Die Farben stehen in `mermaid.css`.

| Rolle | Bedeutung |
| --- | --- |
| `api` | Öffentliche API, Optionen |
| `execution` | Technische Ausführung |
| `math` | Mathematische Verfahren |
| `observation` | Messung, Fortschritt, Statistik |
| `control` | Laufsteuerung, Abbruch |
| `result` | Berechnungsergebnisse |
| `storage` | Persistenz, Suchabdeckung |
| `ui` | Bedienung in CLI und GUI |
| `decision` | Entscheidung; Rauten ohne Rolle erhalten sie automatisch |

Ein Hook mit Abbruch und Fortschritt, etwa `step`, erhält die Rolle `control`.

`legend.mmd` enthält je Rolle einen Legendeneintrag. `rendern.sh` hängt jedem
Diagramm nur die Einträge der genutzten Rollen an. Knoten ohne Rolle meldet
das Skript, `-c` endet dann mit Exit 1.
