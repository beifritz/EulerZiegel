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
sein. Teil B erprobt, wie Swift-Typen und Protokolle dabei helfen.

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
- Die Lernübung zur modularen Organisation folgt in Teil B. Leitregel aus den
  Messungen: außen Laufzeitschalter, in der innersten Schleife eigene Typen
  (sonst bis zu 50 % Mehrkosten).

## Gauß direkt

- Experiment `experiment/gauss-direct` am 2026-12-12 nach `develop` übernommen [VI]:
  `gaussian/direct` ohne Seitenpaartabelle,
  schneller und mit deutlich weniger Speicher als `gaussian/side-pairs`, siehe
  `docs/Experimente/GaussDirektAuswertung.md`. Standard bleibt
  Euklid/side-pairs; `gaussian/direct` ist explizit wählbar [VI]. Offen: Baselines
  der neuen Performance-Tests.

## Gauß – unitäre Zerlegung

- Experiment `experiment/gauss-bounds` nach `develop` übernommen [VI]. In beiden Gauß-Wegen
  wird nur eine Maske pro Komplementpaar berechnet. Bis 10 Mio. stimmen die
  Ziegel und Seitenpaarzahlen mit `develop` überein. Im Release-Vergleich rund
  24 % kürzere Laufzeit direkt und 22 % für Seitenpaare (siehe Changelog).

## Nächstes

### Geplant [VI, 2026-12-13]

#### Teil A – Ausgangspunkt für algorithmusspezifische Filter

Mit „Gauß-Filtern“ sind die eigenen Verfahren gemeint, die bestimmen, welche
Kandidaten Gauß erzeugt und prüft. Das segmentierte Sieb liefert die
Primfaktorzerlegungen. Masken steuern die unitäre Zerlegung in Faktorpaare.
Daraus erzeugt die Suche gültige Seitenpaare und kann ihre Gauß-Erzeuger
ermitteln. Wiederverwendete Puffer sparen dabei Speicherzuteilungen. Die
übernommene Optimierung `gauss-bounds` reduziert die Arbeit bei der Maskenauswahl.

Im archivierten Versuch `archive/gauss-filter` wurden durch ein Missverständnis
die Brute-Force-Filter `parity` und `residues` samt `filterStatistics` auf die
dritte Fläche `b² + c²` beider Gauß-Wege angewandt. Die Ziegel stimmten bis
10 Mio. überein, die Suche war 3–6 % langsamer. Der Versuch wurde am 2026-12-13
verworfen [VI]. Für Teil B folgt daraus, Filter und Kandidatenerzeugung aus
der Struktur des jeweiligen Algorithmus heraus zu organisieren.

#### Teil B – Suchwege und Add-ons in Swift organisieren

Die Lernübung `experiment/addon-modules` startet von `develop`. Sie soll
Gemeinsamkeiten an einer Stelle nutzbar machen und die Eigenheiten bei den
jeweiligen Suchwegen belassen. An Gauß prüfen, welche Stellen der Einbau eines
weiteren Suchverfahrens ändern müsste.

Vor der Gestaltung der Schnittstellen für alle sechs Suchwege erfassen, welche
Kennzahlen im Core ohnehin anfallen, welche günstig ableitbar sind, welche
eigene Messungen brauchen und welche der Suchweg aus seinem Ablauf nicht
ermitteln kann. Funde und abgeschlossene Bereiche haben für GUI und CLI dieselbe
Bedeutung. „Kandidat“ braucht eine Definition je Suchweg. Bei Brute Force kann
es ein ungeprüftes Seitenpaar sein, bei Gauß ein Paar bereits gültiger Partner
vor der Prüfung der dritten Fläche.

1. Katalog `Sources/Configuration/AddOnCatalog.swift` mit beschreibenden Daten je
   Add-on (JSON-Schlüssel, CLI-Option, GUI-Beschriftung, Art, Standard,
   allgemein/wegabhängig, KeyPath). CLI-Einlesen, `--help` und GUI-Abschnitte
   daraus; ein Test gleicht die JSON-Schlüssel mit dem Katalog ab.
2. Add-ons je Datei unter `Sources/Core/Search/AddOns/`; `RuntimeHooks` setzt sich
   daraus zusammen (nur äußere Add-ons, Laufzeitschalter); Profiler-Frames prüfen.
3. Filtertypen aus den Eigenheiten des Algorithmus ableiten. Bei Brute Force
   die vier Kombinationen aus Parität und Residuen samt Schrittweite der
   Direktsuche erproben. Bei Gauß von Sieb, Masken und Partnererzeugung ausgehen.
   Für Euklid die vorhandenen Einschränkungen seiner Tripelerzeugung erfassen.
   Die Zahl der Spezialisierungen dokumentieren.
4. Fähigkeitsprotokolle mit der vorhandenen Core-Tabelle vergleichen.
   Prüfen, ob Fähigkeiten aus den
   Suchweg-Typen abgeleitet werden können und der Dispatcher dadurch einfacher
   wird. Die öffentliche API bleibt gleich.

Zu Teil B gehören zwei eigenständig mit `swiftc` ausführbare Lernbeispiele.

- [ProtocolLesson.swift](Experimente/ProtocolLesson.swift) zeigt Protokolle mit
  Pflichtanforderungen, Standardverhalten und `associatedtype` für Add-ons,
  Filter und Suchwege. Das Beispiel vergleicht generische Filter mit `any`
  bei Filterwahl zur Laufzeit.
- [CapabilityLesson.swift](Experimente/CapabilityLesson.swift) konkretisiert
  Schritt 4 mit Fähigkeitsprotokollen. Es zeigt, wie der Compiler etwa die
  Reservierung für `gaussian/direct` ausschließen kann, weil dieser Suchweg
  keine Seitenpaartabelle verwendet.

Je Schritt die Release-Performance gegen die Baselines prüfen und erfolgreiche
Schritte einzeln committen. Schritte mit nachweisbarer Verlangsamung verwerfen.
Lesbarkeit, Aufwand für einen weiteren Suchweg, Laufzeit, Spezialisierungen und
Kompilierzeit in `docs/Experimente/AddonModulesAuswertung.md` festhalten.
Übernahmeentscheidung [VI].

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
