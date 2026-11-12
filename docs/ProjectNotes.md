# ProjectNotes

> Die verbindlichen Arbeits-, Git- und Versionsregeln stehen in der
> `AGENTS.md` im Projekt-Root.

## Offene Aufgaben

### 1. CLI und GUI weiterentwickeln

Priorität: hoch; aktueller Schwerpunkt.

- CLI und GUI in kleinen, überschaubaren Schritten zu einer benutzbaren
  Anwendung weiterentwickeln; den Funktionsumfang bewusst begrenzen, damit
  sichtbarer Fortschritt entsteht.
- Die vorhandenen Algorithmen dienen vorerst der Datenerzeugung und der
  Auswahl zwischen mehreren Suchverfahren. Ihre Optimierung ist derzeit
  kein Schwerpunkt.
- Den Core vorerst nur für Anforderungen von CLI und GUI oder zur Behebung
  von Fehlern anpassen.
- Gemeinsame JSON-Laufprofile sind implementiert: CLI über `--profile`,
  GUI mit editierbaren Einstellungen sowie Lade- und Speicherdialog.
  Beispiel: [vergleich.json](vergleich.json); Bedienung und Format siehe
  [README](../README.md#nutzung). Der gemeinsame Konfigurationscode liegt
  außerhalb des Cores; dessen API bleibt unverändert.
- Weitere Algorithmen, Parallelisierung mit Threads sowie GPU-/NPU-Ideen
  zurückstellen. Künftige Experimente getrennt von der regulären
  Weiterentwicklung durchführen; Playground oder `Core/Experimental` sind
  mögliche Orte, die Entscheidung ist noch offen.

### 2. Spätere Performance-Untersuchungen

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
