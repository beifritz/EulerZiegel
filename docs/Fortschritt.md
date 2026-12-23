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

## Abstimmung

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
die verfügbaren Pakete und aktiven Kerne begrenzt. Die
Vorschläge für Euklid und Gauß bei 10.000 bis 100.000 Kanten, höchstens so
vielen wie ausgewählt. Brute Force erlaubt bis hinunter zu einer Kante und
berücksichtigt die höchste ausgewählte Kante sowie Debug oder Release.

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

Kanten/s steht als Drehzahlmesser in der Ziegelzeile, unabhängig von der Workerzahl.
Die Automatik beginnt ohne Balken, damit kurze Scans nicht aufblitzen. Sie erkennt
langsame Pakete, sobald ein aktives Paket 1 s überschreitet oder nach der ersten vollen
Welle (so viele Pakete wie Worker) die mittlere Paketzeit bei 1 s oder darüber liegt; dann
erscheinen die Balken und bleiben bis zum Ende des Laufs. Liegt nach der ersten Welle die
mittlere Paketzeit darunter und läuft kein Paket länger, zeigt ein Hase die schnellen
Pakete. Ein kurzes Randpaket am Anfang (z. B. eine einzelne Kante) macht die Pakete so
nicht schnell. Der Schalter am Ende der
Zeile „Pakete“ erscheint während der Suche und wechselt reihum zwischen „auto“, „an“ und
„aus“. Eine feste Wahl ist farbig und bleibt über Läufe erhalten, z. B. gegen das Hin und
Her der Automatik bei Paketen um 1 s.
