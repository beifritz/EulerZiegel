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

## Später, bei konkretem Bedarf

- Entscheiden, welche zusätzlichen Eigenschaften oder Sortierungen beim Erkunden
  tatsächlich helfen.
- Eine exakte Raumdiagonalenprüfung bei Bedarf für die Darstellung ergänzen.
  Die angezeigten Näherungswerte erlauben keine solche Klassifikation.
- Zählreihen primitiver Ziegel bis zur größten Kante X aufbauen; daraus
  Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
- Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen.
  Die GUI und die CLI sammeln derzeit sämtliche Ziegel im Speicher;
  die öffentliche Bereichsfolge allein beseitigt diese Speichergrenze nicht.
- Performance ausschließlich in optimierten Builds mit reproduzierbaren Eingaben
  vergleichen. Experimentmessungen dienen als Vergleichsbasis, nicht automatisch
  als Messwerte des jetzigen Core. Bei nachgewiesenem Engpass mit Instruments
  prüfen; Inlining, Bitmasken oder andere Hotpath-Änderungen erst daraus ableiten.
- Kosten und Nutzen der optionalen Filter für Brute Force später messen.
  Für Euklid sind derzeit keine optionalen Filter vorgesehen; andere geeignete
  Filter können später untersucht werden.

GPU-Ansätze und Rechenzentrumsbetrieb bleiben zurückgestellt.

## Nächstes

- Kosten der Core-Fortschrittserfassung bei vielen Workern untersuchen und
  Möglichkeiten zur Verringerung prüfen. Fortschritt bleibt bei weiteren
  Hotpath-Vergleichen standardmäßig eingeschaltet; Messungen ohne Fortschritt
  dienen zur Einordnung seines Anteils.
- Einen dauerhaften Schalter zum Abschalten des Fortschritts für Messungen später
  prüfen; Platzierung und Bedienung (Profil, CLI oder Messwerkzeug) sind offen.
