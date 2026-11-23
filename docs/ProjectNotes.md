# ProjectNotes

Diese Datei hält das Zielbild und mögliche spätere Arbeiten fest.
Arbeitsregeln stehen in [AGENTS.md](../AGENTS.md), Nutzung und API in
[README.md](../README.md), Begriffe im [Glossar](Glossar.md).
Abgeschlossene Arbeiten und Entscheidungen stehen im [Changelog](../CHANGELOG.md);
frühere Planungsstände bleiben über Git nachvollziehbar.

## Zielbild [VI]

- Persönliche Neugier und Lernen stehen im Mittelpunkt; praktischer Nutzen oder
  wissenschaftliche Neuheit werden nicht vorausgesetzt. Der eigene Mac mit
  16 GB RAM bildet den Rahmen; Rechenzentrum und Zahlenrekorde sind kein Ziel.
- Verlässliche, vollständige Daten für klar definierte Suchbereiche schaffen.
  Die CLI dient zum Vergleichen und Kontrollieren, die GUI zum Erkunden der Daten
  und zum schrittweisen Lernen von SwiftUI.
- Vor allem primitive Euler-Ziegel betrachten; Skalierungen getrennt behandeln.
  Formen und Kantenverhältnisse vergleichen, unterschiedliche Sortierungen
  erkunden. Die Raumdiagonale ist eine optionale Eigenschaft.
- Die Anzahl primitiver Ziegel mit größter Kante höchstens X untersuchen:
  exakte Zählwerte, vermutetes Wachstum sowie obere und untere Schranken.
  Beobachtung, Vermutung und Beweis ausdrücklich unterscheiden.

## Nächstes: Testbereinigung validieren

- Testcode am 23.11.2026 gestrafft; auf ausdrücklichen Wunsch von [VI]
  noch nicht gebaut oder ausgeführt. Die früheren 147 bestandenen Fälle
  beziehen sich auf den Stand vor dieser Bereinigung.
- Nächste Runde: Scheme `EulerZiegelCore` mit Testtarget bauen und Tests ausführen.
  Compiler-/Testfehler beheben, besonders Worker-Barriere und deterministischen
  Abbruch der direkten Bereichsfunktionen prüfen. Erst dann Bereinigung als
  validiert abschließen und diesen Abschnitt entfernen.
- Gemeinsame Ergebnis-/Countmatrix deckt alle vier Suchwege, Filter und 1/3 Worker
  ab. CLI-/Profilmatrix zusammengeführt; doppelte Vergleiche und GUI-Pollingtest
  entfernt. Unabhängige Paarreferenz, Zahlen-/Bereichsgrenzen, Speicherfreigabe
  und GUI-Neustartschutz bleiben erhalten. Produktionscode unverändert.

## Später, bei konkretem Bedarf

- Entscheiden, welche zusätzlichen Eigenschaften oder Sortierungen beim Erkunden
  tatsächlich helfen.
- Vor einer weiteren Nutzung von `Brick.volume: Int` dessen Überlaufverhalten
  klären; die GUI verwendet bereits `Decimal` für den zulässigen Suchbereich.
- Ganzzahligkeit der Raumdiagonale bei Bedarf exakt prüfen. Die angezeigten
  Näherungswerte erlauben keine solche Klassifikation.
- GUI-Eingaben für Workerzahl und Bereichsgröße nur bei Bedarf ergänzen;
  derzeit werden diese Werte über Profile gesetzt.
- Zählreihen primitiver Ziegel bis zur größten Kante X aufbauen; daraus
  Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
- Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen.
  Die öffentliche Suche sammelt derzeit sämtliche Ziegel im Speicher;
  die interne Bereichsverarbeitung allein beseitigt diese Speichergrenze nicht.
- Performance ausschließlich in optimierten Builds mit reproduzierbaren Eingaben
  vergleichen. Experimentmessungen dienen als Vergleichsbasis, nicht automatisch
  als Messwerte des jetzigen Core. Bei nachgewiesenem Engpass mit Instruments
  prüfen; Inlining, Bitmasken oder andere Hotpath-Änderungen erst daraus ableiten.
- Kosten und Nutzen der optionalen Filter später messen. Bei korrekt erzeugten
  MN-Seitenpaaren sind die aktuellen Paritäts-/Residuenprüfungen redundant;
  sie bleiben auf Wunsch von [VI] vorerst trotzdem wählbar.

GPU-/NPU-Ansätze und Rechenzentrumsbetrieb bleiben zurückgestellt.
