# Diagramme

## Core

- [Übersicht](core/Uebersicht.mmd) – öffentliche API, Vorbereitung, Bereichsausführung und Ergebnis.
- [Suchwege](core/Suchwege.mmd) – die sechs registrierten Wege, ihre Optionen und gemeinsamen Bausteine.
- [Hooks und Add-ons](core/Hooks.mmd) – Auswahl der Worker-Variante und Einhängepunkte.
- [SidePairs](core/SidePairs.mmd) – Paarquellen und gemeinsame Tabellenschleife.
- [Gauß direkt](core/GaussDirekt.mmd) – Partnerpuffer und paarweise Prüfung je größter Kante.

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
Konfiguration und Stil. Daran erkennt das Skript veraltete SVGs auch nach einem
`git checkout`. mmdc rendert reproduzierbar, unveränderte Diagramme ergeben
keinen Diff.

Die Legende weist die Stilklassen über Knoten-IDs zu (`class Store,Coverage storage`).
Gleiche Rollen tragen deshalb in allen Diagrammen dieselbe ID.
