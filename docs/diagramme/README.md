# Diagramme

## Core

### Übersicht

Öffentliche API, Vorbereitung, Bereichsausführung und Ergebnis. [Quelle](core/Uebersicht.mmd)

![Übersicht](core/Uebersicht.svg)

### Suchwege

Die sechs registrierten Wege, ihre Optionen und gemeinsamen Bausteine. [Quelle](core/Suchwege.mmd)

![Suchwege](core/Suchwege.svg)

### Hooks und Add-ons

Auswahl der Worker-Variante und Einhängepunkte. [Quelle](core/Hooks.mmd)

![Hooks und Add-ons](core/Hooks.svg)

### SidePairs

Paarquellen und gemeinsame Tabellenschleife. [Quelle](core/SidePairs.mmd)

![SidePairs](core/SidePairs.svg)

### Gauß direkt

Partnerpuffer und paarweise Prüfung je größter Kante. [Quelle](core/GaussDirekt.mmd)

![Gauß direkt](core/GaussDirekt.svg)

Beide Schleifendiagramme verwenden dieselbe Prüfung der dritten Flächendiagonale
über `Side.perfectFaceDiagonal`. Das SidePairs-Diagramm zeigt die Quadratprüfung
im Detail.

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
| `decision` | Entscheidung; Rauten ohne Rolle erhalten sie automatisch |

`legend.mmd` enthält je Rolle einen Legendeneintrag. `rendern.sh` hängt jedem
Diagramm nur die Einträge der genutzten Rollen an. Knoten ohne Rolle meldet
das Skript, `-c` endet dann mit Exit 1.
