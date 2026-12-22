# Fortschritt, Abstimmung und Laufzeitanalyse

Wie GUI und CLI Fortschritt melden, Workerzahl und Paketgröße abstimmen und
Laufzeiten auswerten. Die Bedienung steht in der [README](../README.md#gui),
die Begriffe im [Glossar](Glossar.md).

## Fortschritt im Core

Danach zeigen
GUI und CLI den gemeinsamen Arbeitsstand der Suchphase; die Phasennamen liefert
der Suchweg (`EulerCore.Path.preparationPhase`/`searchPhase`, z. B. „Skalieren und
Suchen“ bei Euklid SidePairs). Die Phasenwerte
mitteln die Anteile aller Bereiche gleichgewichtet, auch noch nicht gestartete Bereiche
zählen als null. Die Rückmeldungen erfolgen gebündelt aus äußeren Schleifen; die Werte
sind keine Zeitprognose. Die Hooks prüfen den Abbruch alle 256 äußeren Schritte.
Beide Brute-Force-Wege prüfen zusätzlich innerhalb der langen Partnerschleifen.
Das Fortschritts-Add-on bestimmt aus der Schrittzahl jedes Arbeitspakets
einen eigenen Abstand (Zweierpotenz ab einem Schritt). Bei bis zu 16 äußeren
Schritten nutzen beide Brute-Force-Wege zusätzlich die Position im b-Intervall
an den Abbruchkontrollpunkten. So kann selbst eine einzelne große Kante
Zwischenstände liefern. Während einer langen c-Schleife bleibt der angezeigte
Stand bis zum nächsten b-Kontrollpunkt unverändert. Das Add-on meldet
höchstens 256 Zwischenstände je Aufruf und immer den Abschluss. Ein vollständig abgeschlossener Bereich zählt separat.
Im Liefertakt bearbeitet ein Aufruf nur einen Teilbereich des Pakets. `EulerCore.Progress`
rechnet dessen Anteil über `configuration.package(containing:)` auf das Paket um; die
Anzeige bewegt sich so auch innerhalb eines Teilstücks.

## Abstimmung und Kalibrierung

„Automatisch abstimmen“ aktualisiert Worker und Paketgröße bei Änderungen
der Auswahl und sperrt beide Eingaben, bis die Automatik ausgeschaltet wird.
Der Schalter gilt für den jeweiligen Dialog bzw. die Scan-Sitzung. Im JSON
stehen die Zahlenwerte. Gespeicherte Scans behalten die Paketgröße aus dem Editor.
Bereits gesicherte Kanten entfallen beim Start. Der Prüflauf stimmt seine
Paketgröße auf die noch zu prüfenden Kanten ab.
Die App und die CLI mit `--tune` streben vier Pakete je aktivem Kern an.
Die Automatik rundet auf 1, 2 oder 5 je Zehnerpotenz ab (2.501 wird 2.000).
Manuell gewählte Paketgrößen bleiben frei. Auswahlgrenzen und Lücken schneiden
Pakete am Raster ab Kante 1 zu. Die Workerzahl ist auf
die verfügbaren Pakete und aktiven Kerne begrenzt. Ohne Messung liegen die
Vorschläge für Euklid und Gauß bei 10.000 bis 100.000 Kanten, höchstens so
vielen wie ausgewählt. Brute Force erlaubt bis hinunter zu einer Kante und
berücksichtigt die höchste ausgewählte Kante sowie Debug oder Release.

In der App startet „Jetzt messen“ eine kurze Probe ohne Datenbankeinträge.
Die Probe verteilt bis zu zwei Stichproben je Kern über die Auswahl und schließt
die höchste Kante ein. Nach drei Sekunden einschließlich Vorbereitung fordert
die App den Abbruch an. Bei Abbruch oder Fehler bleibt eine frühere Messung
erhalten. „Neu messen“ ersetzt sie nach erfolgreichem Abschluss.

Der Regler „Zielzeit je Paket“ reicht von 10 bis 60 Sekunden in 5-Sekunden-Schritten.
Die Zielzeit wirkt auf die automatische Paketgröße nach der Messung, auch über
100.000 Kanten hinaus; der Speicher wächst kaum mit der Paketgröße. Vorgabe
sind 10 Sekunden für Brute Force und 30 Sekunden für die übrigen Suchwege.
Die App verwendet den Durchsatz des langsamsten Probepakets ohne Vorbereitung.
Die Zeit ist ein Richtwert. Kleine Auswahlen, Bestandsgrenzen und die Verteilung
auf mehrere Worker können deutlich kürzere Pakete ergeben.

Alle Fenster teilen die Messwerte bis zum Beenden der App. Suchweg, Optionen,
kleinste Kante und Größenordnung der höchsten gewählten Kante bestimmen, ob
eine Messung passt. Ein Wechsel der Zielzeit je Suchweg nutzt dieselbe Messung.
Die CLI verwendet die Grundregel ohne Messung.

## Laufzeitanalyse

Der Durchsatz zählt die Kanten abgeschlossener Pakete pro Sekunde Suchzeit
ohne Vorbereitung und erscheint nach dem ersten abgeschlossenen Paket.
„Laufzeitanalyse“ lässt sich nach dem ersten messbaren Paket aufklappen.
GUI und CLI werten ausschließlich die im aktuellen Lauf abgeschlossenen
Pakete aus. Der Gesamtdurchsatz bezieht sich auf die seit der Vorbereitung
verstrichene Suchzeit. Die Rate je Worker teilt dieselbe Kantenanzahl durch
die Summe der Paketzeiten. Parallel verbrachte Zeit zählt dort mehrfach.
Die Restzeit teilt die noch nicht abgeschlossenen Kanten durch den
Gesamtdurchsatz. Laufende Pakete zählen dabei ganz, Lücken gar nicht.
Bei teurer werdenden Kanten und wenigen Restpaketen kann die Schätzung
deutlich abweichen. Nach Stop entfällt sie.

Der Vorschlag für eine Wiederholung verwendet den gemessenen Durchsatz
je Worker und die beim Start gewählte Zielzeit. Die CLI nutzt 10 Sekunden
für Brute Force, sonst 30 Sekunden. Die Größe ist auf den längsten
Auswahlbereich und ungefähr vier Pakete je paralleler Aufgabe begrenzt.
Der Vorschlag darf über 100.000 liegen. Er verändert weder die laufende
Suche noch die Einstellungen oder die Kalibrierung.

Ab dem zweiten messbaren Paket zeigt die Analyse, wie lange dessen
tatsächliche Kantenzahl beim bisherigen mittleren Durchsatz je Worker
gedauert hätte. Die Reihenfolge ist die der Paketabschlüsse, auch bei
gleichzeitig gestarteten Paketen. Der Prognosefehler teilt die Summe
der absoluten Zeitabweichungen durch die Summe der verglichenen Zeiten.
Er bewertet die Durchsatzannahme. Die vorgeschlagene Paketgröße wird
im Beobachtungsmodus nicht ausgeführt.
