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

## Übergang vom Core zu GUI und CLI [VI]

Der Core soll einen stabilen Stand erreichen, auf dem sich neue Suchideen wie
Gauß mit wenigen, klaren Änderungen einbinden lassen. Jeder Suchweg soll seine
Eigenheiten und Fähigkeiten nachvollziehbar beschreiben. Die gemeinsame
Bereichsausführung und Ergebnisübergabe sollen von weiteren Suchwegen nutzbar
sein. Die mit Teil B eingeführten Swift-Typen und Protokolle bilden dafür
die Grundlage.

Diese Core-Phase ist abgeschlossen, wenn der Einbau eines weiteren Suchwegs
einen klaren Weg hat und GUI sowie CLI sich auf die dokumentierten Ergebnisdaten
und Kennzahlen verlassen können. Danach gilt als Arbeitsfokus **60 % GUI,
30 % CLI und 10 % Core**. SQL-Speicherung ist ein eigener, zeitlich offener
Arbeitsblock außerhalb dieser Aufteilung.

## Zielbild: nachvollziehbare Datensammlung

- Primitive pythagoräische Tripel und Euler-Ziegel lokal und schrittweise
  sammeln. Ob skalierte Daten dauerhaft gespeichert oder bei Bedarf abgeleitet
  werden, bleibt zu untersuchen.
- Datensätze anhand ihrer kanonischen mathematischen Werte eindeutig erkennen.
  Jeder Datensatz verweist auf seinen Erzeugungslauf und dokumentierte Prüfungen;
  verfügbare Erzeugungsparameter können diese Herkunft ergänzen.
- Vollständigkeit gesondert vom einzelnen Fund festhalten: abgeschlossene
  Suchbereiche mit Grenzen, Suchvertrag, Verfahren und Laufkennung dokumentieren.
  Eine Sortierreihenfolge allein belegt keine lückenlose Abdeckung.
- Einen späteren Dauerlauf so gestalten, dass abgeschlossene Bereiche dauerhaft
  gesichert und nach Unterbrechungen fortgesetzt werden können. Der Bestand soll
  sich schrittweise der jeweils gültigen maximalen Suchkante nähern.
- Je Suchlauf Lauf-ID, Profilname, effektiv angewandte Konfiguration
  einschließlich Überschreibungen, Softwareversion und Git-Stand erfassen.
  Dauer und Abschlussstatus beim Ende des Laufs ergänzen. Funde und
  abgeschlossene Bereiche über die Lauf-ID zuordnen. Damit lassen sich Messungen
  vergleichen und später in SQL gespeicherte Ergebnisse nachvollziehen.
- Hotpath-Untersuchungen bleiben eigenständige Messungen. Unabhängige
  Ergebnisvergleiche und Prüfungen sollen Vertrauen in eine spätere
  Testreferenz schaffen. Beobachtungen und nachgewiesene Vollständigkeit
  unterscheiden.
- SQL-Schema und konkrete Speichertechnik bleiben offen. Der Core bleibt
  unabhängig von der Speicherung.

## Gauß-Strategie

- Das Experiment `experiment/gauss` ist nach `develop` übernommen. `gaussian` ist
  die dritte wählbare Strategie und startete im Modus `side-pairs` (Euklid
  bleibt Standard). Sie erzeugt Partner je größter Kante aus der per Sieb
  bestimmten Primfaktorzerlegung
  (unitäre Zerlegung), mit Erzeuger `(k, w)`. Ergebnisse stimmen in Tests mit
  Euklid und Brute Force überein. Die Laufzeit ist zweitrangig; eine Einordnung
  (`swiftc -O`, ein Worker) ergab bis 1 Mio. 0,69 s gegenüber 0,38 s für Euklid,
  bei identischen Ziegellisten (siehe Changelog).
- Das Speicherexperiment ist auf `experiment/datenspeicherung` pausiert.

Offen für die Fortsetzung:

- `Brick.gaussianFaceGenerators` liefert Erzeuger und Gaußsche Primzerlegung je Fläche;
  erste Beobachtungen in `docs/Experimente/GaussAuswertung.md`. Offen: faire,
  nach Erzeugernorm gewichtete Grundlinie, gehäufte Erzeuger wie `22+17i` mit
  bekannten Ziegelfamilien abgleichen, Nutzung für GUI und Speicherung.
- Ausblick: Die Raumdiagonale ist eine Summe dreier Quadrate; dafür wären
  Quaternionen statt Gaußscher Zahlen der passende Rahmen.

## Add-ons über Hooks

- Experiment `experiment/addons` am 2026-12-12 nach `develop` übernommen [VI]:
  alle fünf Suchwege über Hooks, Filterstatistik
  (Brute Force), Signposts je Bereich; gemessen mit einem und 100 Workern, siehe
  `docs/Experimente/AddonsAuswertung.md`. Filter bleiben Suchvertrag [VI].
  Fähigkeiten je Suchweg als Core-Tabelle, Profil in Blöcken search/run/addOns.
  Offen: Signposts in Instruments
  sichtprüfen; Filterstatistik in der GUI grafisch darstellen; Fortschrittskosten bei
  vielen Workern (Euklid ~12 %) unabhängig vom Experiment.
- Die Lernübung zur modularen Organisation folgt in `experiment/addon-modules`. Leitregel aus den
  Messungen: außen Laufzeitschalter, in der innersten Schleife eigene Typen
  (sonst bis zu 50 % Mehrkosten).

## Gauß direkt

- Experiment `experiment/gauss-direct` am 2026-12-12 nach `develop` übernommen [VI]:
  `gaussian/direct` ohne Seitenpaartabelle,
  schneller und mit deutlich weniger Speicher als `gaussian/side-pairs`, siehe
  `docs/Experimente/GaussDirektAuswertung.md`. Standard bleibt
  Euklid/side-pairs; `gaussian/direct` ist explizit wählbar [VI].

## Gauß – unitäre Zerlegung

- Experiment `experiment/gauss-bounds` nach `develop` übernommen [VI]. In beiden Gauß-Wegen
  wird nur eine Maske pro Komplementpaar berechnet. Bis 10 Mio. stimmen die
  Ziegel und Seitenpaarzahlen mit `develop` überein. Im Release-Vergleich rund
  24 % kürzere Laufzeit direkt und 22 % für Seitenpaare (siehe Changelog).

## Nächstes

### GUI

- Auswahlwerte und Menüverhalten der Suchoptionen in der App manuell prüfen.
  Die Optionszeilen wurden bereits für alle sechs Suchwege gesichtet.

### Suchstruktur

Das separate Experiment `experiment/search-structure` untersucht
Gemeinsamkeiten der sechs Suchwege.

1. Hook-Auswahl für Grundfunktion und Laufzeit-Add-ons zentralisieren.
   Die Filterstatistik bleibt auf `CountsFilterSteps` beschränkt. Damit hat
   Euklid direkt wieder zwei Hook-Spezialisierungen. Das Release-Framework
   wächst gegenüber `develop` von 530.336 auf 534.160 Byte (+0,7 %);
   im WIP waren es 580.064 Byte (+9,4 %).
   Core-Tests grün. Euklid direkt liefert bis 10 Mio. dieselben 180.953
   sortierten Ziegel (SHA-256 `fda231e8f8a77c92d03c006d9e43a55f560b71317c3a062cdaf66ac79161e5ba`)
   und 26.809.924 Tripel.
   Die Release-Performance-Suite ergibt für Euklid direkt im Standard
   −1,0 % ohne und +2,6 % mit Add-ons. `mn-step` liegt im ersten Durchlauf
   bei +6,6 %, in zwei gezielten XCTest-Nachmessungen im Mittel bei +3,7 %
   (0,215 → 0,223 s). Im abwechselnden CLI-Vergleich (neun Läufe je Stand,
   150.000, ein Worker und ein Bereich) für `mn-step` im Median +0,9 % ohne
   und −1,7 % mit Add-ons. Die Ursache der unterschiedlichen Messwerte bleibt
   offen. Im regulären XCTest-Vergleich lag `mn-step` damit über der
   Vergleichsschwelle von +3 %.
   Gezielte XCTest-Nachmessung mit `SWIFT_DETERMINISTIC_HASHING=1` in
   temporären Testkonfigurationen, je drei abwechselnde Läufe mit zehn
   Iterationen: 0,22036 → 0,22007 s im Mittel (−0,1 %). Unter dieser
   kontrollierten Bedingung ließ sich die Mehrlaufzeit nicht reproduzieren.
   Ein Experimentlauf lag weiterhin über seiner gespeicherten
   XCTest-Baseline (+11 % gegenüber erlaubten +10 %). Die Baseline-Dateien
   und Toleranzen blieben unverändert.
2. SidePairs-Gerüst generisch mit Paarquelle je Verfahren – umgesetzt:
   `SidePairTable.scan` mit `SidePairSource` (`EuclidScaledPairs`,
   `BruteForcePairs<F>`, `GaussianPartners<S>`); `SidePairCollector` ist darin
   aufgegangen. Ergebnisse identisch, Laufzeit in Toleranz, Binary −0,4 %
   (Messwerte im Changelog).
3. Ordner je Verfahren – umgesetzt: `Search/Euclid/`, `Search/BruteForce/`,
   `Search/Gaussian/` (Direkt, SidePairs, Achsen); Gemeinsames bleibt in
   `Search/`, `Search/Filters/` entfällt.
4. Stammordner `Core/Algorithms/` mit verfahrensspezifischer Mathematik,
   `Core/AddOns/` direkt unter `Core/` – umgesetzt [VI].

Offen: Euklid SidePairs springt je Build zwischen ≈ 2,4 s und ≈ 2,6 s
(10 Mio., ein Worker) ohne Codeänderung. Ursache untersuchen (Codeanordnung,
Inlining von `Array<Side>`-Operationen), bevor das schnellere Niveau gezielt
festgehalten oder das Experiment nach `develop` übernommen wird.

Prüfung je Schritt: Core-Tests (`xcodebuild test -scheme EulerZiegelCore`),
Performance-Schema vorher/nachher (Standardwege ±3 %, Euklid SidePairs ±5 %),
Release-CLI-Hash bis 10 Mio., Explosionsmaß (`/tmp`-Skript neu anlegen: Zeilen,
Typen, Spezialisierungen per `nm | swift demangle`, Binary, Clean Build).

Teil A (archivierter Gauß-Filterversuch) und Teil B (modulare Suchwege und
Add-ons, in `develop` übernommen) sind abgeschlossen. Details stehen im
[Changelog](../CHANGELOG.md) und in der
[Auswertung zu Teil B](Experimente/AddonModulesAuswertung.md).

### Weitere Punkte

- Identität, Bereichsabdeckung und Wiederaufnahme zunächst an einem kleinen,
  überprüfbaren Beispiel untersuchen; danach einen ersten Umsetzungsschritt wählen.

- Fortschrittskosten bei vielen Workern mit dem vorhandenen Schalter erneut
  vergleichen und Möglichkeiten zur Verringerung prüfen. Bei Hotpath-Vergleichen
  bleibt Fortschritt standardmäßig eingeschaltet; Messungen ohne Fortschritt
  dienen zur Einordnung seines Anteils.
- Fortschrittsauswertung und Anzeige für CLI und GUI bei konkretem Bedarf
  weiterentwickeln; zusätzliche Core-Daten sind noch nicht festgelegt.
- Zusätzliche Eigenschaften oder Sortierungen zum Erkunden der Ziegel bei
  konkretem Bedarf auswählen.
- Eine exakte Raumdiagonalenprüfung für die Darstellung bei Bedarf ergänzen;
  die angezeigten Näherungswerte erlauben keine solche Klassifikation.
- Zählreihen primitiver Ziegel bis zur größten Kante X aufbauen; daraus
  Formvergleiche, Zählkurven und überprüfbare Vermutungen entwickeln.
- Für größere Ergebnismengen bereichsweise Ausgabe oder Export prüfen.
  Die GUI und die CLI sammeln derzeit sämtliche Ziegel im Speicher;
  die öffentliche Bereichsfolge allein beseitigt diese Speichergrenze nicht.

GPU-Ansätze und Rechenzentrumsbetrieb bleiben zurückgestellt. Performance wird
in optimierten Builds mit reproduzierbaren Eingaben verglichen; ältere
Experimentmessungen sind nicht automatisch Messwerte des aktuellen Core.
