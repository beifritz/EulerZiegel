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

## Offene Aufgaben

### 1. CLI und GUI weiterentwickeln

Priorität: hoch; aktueller Schwerpunkt.

- Als nächsten GUI-Schritt die im Zielbild beschriebene Ergebnistabelle umsetzen
  und ihre Ausgabe mit demselben CLI-Suchlauf vergleichen.
- Den bestehenden Core vorerst für GUI-Anforderungen und Fehlerkorrekturen
  anpassen; eine algorithmische Erweiterung separat prüfen (siehe unten).

### 2. Separates m/n-Experiment prüfen

- Das m/n-Verfahren mit parallelen Kantenbereichen wird separat im Projekt
  `EulerZiegel-MN-Array` unter `Developer/Experimente` untersucht; Messungen
  stehen dort in `MESSUNGEN.md`. Eine Übernahme in den Core erst nach Prüfung
  von Suchvertrag und Ergebnisgleichheit. GPU-/NPU-Ideen bleiben zurückgestellt.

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
