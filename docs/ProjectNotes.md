# ProjectNotes

Diese Datei hält die aktuelle Richtung und offene Aufgaben fest.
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

## Aktuelle Richtung: kompakter Core und kleine öffentliche API

Weitere Änderungen sollen konkrete Doppelungen, Fehler oder Anforderungen lösen.

- Gemeinsame Mathematik und primitive MN-Erzeugung einmal implementieren;
  Unterschiede nur dort erhalten, wo die Verfahren fachlich anders arbeiten.
- Die beiden Euklid-Wege teilen die primitive Erzeugung, behalten aber ihre
  unterschiedliche Ziegelbildung. Direkte Brute Force bleibt unabhängig von
  der MN-Erzeugung und dient als Referenz für kleine Vergleichsbereiche.
- Öffentlicher Sucheinstieg ist `EulerCore.search` mit geprüfter Konfiguration.
  CLI und GUI verwenden dieselben fachlichen Regeln; Dateiformat und Darstellung
  bleiben außerhalb des Core. Profile haben keine Versionierung oder Migration.
- Algorithmus und Ausführungsmodus bleiben getrennt. Gemeinsame Bereichsverarbeitung
  statt eigener Task-Verwaltung pro Algorithmus; mehrere Worker vorerst nur bei
  SidePairs. Teilbereiche begrenzen die größte Kante, kleinere Partner weiterhin
  die globalen Suchgrenzen.
- Keine zusätzlichen Wrapper, Klassenhierarchien oder öffentlichen Typen ohne
  konkreten Aufrufer. Unterschiedliche Suchverträge nicht zur Codeverkürzung
  vermischen.

## Nächste Schritte

### Bedienung auf dem Mac abschließend prüfen

Die interaktive Prüfung bleibt offen: Das Device-Interaction-Werkzeug unterstützt
macOS nicht; die Vorschau ist mit der aktuellen Optimierung `-O` blockiert.

Manueller Prüflauf in der App (kleiner Suchbereich `1...1000`):

- Euklid/SidePairs und Brute Force/Direkt wählen, Filter wechseln und scannen.
  Beim Wechsel zu Euklid/Direkt muss die Filterauswahl verschwinden.
- Profil speichern, Einstellungen ändern und das Profil wieder laden;
  Werte und verfügbare Optionen müssen zum gespeicherten Profil passen.
- „Nur primitive Ziegel“ umschalten: sichtbare Anzahl ändert sich,
  Gesamtanzahl bleibt erhalten. Sortierung über a/b/c prüfen.
- Eine Zeile auswählen: Kanten, Primitivität, Form und Volumen ansehen;
  Diagonalen aufklappen. Bei ausgeblendeter Auswahl verschwinden die Details.
- Neuen Scan starten: alte Ergebnisse und Auswahl verschwinden.
  Stop und erneuten Start prüfen; Fenster auch mit offenen Details verkleinern.

Nach dem Prüflauf entscheiden, welche zusätzlichen Eigenschaften oder
Sortierungen beim Erkunden tatsächlich helfen.

## Später, bei konkretem Bedarf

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
