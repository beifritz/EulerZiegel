# Architekturcheck vor der Workerzeit

Stand 806d581 auf develop. Die Empfehlungen [CA] betreffen die geplante
Lieferung von Teilergebnissen während eines laufenden Arbeitspakets.

## Wer steuert und wer bestätigt?

| Lauf | GUI | CLI | Wann zählt das Ergebnis? |
| --- | --- | --- | --- |
| Freier Scan | `ScanViewModel` nimmt Lieferungen an und bündelt Tabellenupdates. | `CLIController` wertet Core-Lieferungen direkt aus. | Mit der Berechnung. Es gibt keine dauerhafte Bestätigung. |
| Gespeicherter Scan | `ScanViewModel` zeigt die gelieferten Bereiche an. | `CLIController` zählt dieselben Lieferungen. | `StoredSearch.run` ruft erst `record`, dann `deliver` auf. |
| Prüfung | `CheckViewModel` trennt laufende Berechnung und Prüfergebnis. | `CLIController.runCheck` zählt bestätigte Prüfungen. | `StoredCheck.run` meldet per `onBatch` den Fortschritt. Erst nach vollständigem Bestandsbereich, Vergleich und `record` folgt `deliver`. |

[GUI](../Sources/GUI/EulerZiegelApp/) und [CLI](../Sources/CLI/CLIController.swift)
haben unterschiedliche Aufgaben bei Anzeige und Abbruch. Die gemeinsame
Fachlogik liegt bereits in [StoredSearch](../Sources/Storage/StoredSearch.swift)
und [StoredCheck](../Sources/Storage/StoredCheck.swift).

Die Fenster teilen sich Scan und `StoreViewModel` mit Datenbank und Prüfauftrag.
Die Navigation bleibt pro Fenster lokal. `ScanMode.start` prüft auf dem MainActor
die Belegung vor dem Start. Ein zweites Fenster kann den laufenden Auftrag
aufrufen und stoppen. Es kann keinen zweiten Lauf parallel starten.
Beim freien Scan gibt Stop den Neustart sofort frei. Laufkennung und Revision
schützen die Anzeige vor verspäteten Ergebnissen, während die alte Rechnung
noch auslaufen kann. Bei Datenbankläufen bleibt die Sperre bis zum Neuladen
bestehen. Neue Einstiegspunkte müssen dieselbe Startprüfung verwenden.

## Vor der Integration

1. **Leser von offenen Schreibtransaktionen trennen.** In
   [SQLiteStore](../Sources/Storage/SQLiteStore.swift) umfasst `transaction`
   mehrere Aufrufe. `FULLMUTEX` serialisiert einzelne SQLite-Aufrufe.
   `StoreViewModel.bricks` und `rangeTimes` können währenddessen über dieselbe
   Verbindung lesen. So könnte eine Tabelle Funde zeigen, die ein späterer
   Fehler im selben Bereich wieder zurückrollt. Kleinster Schritt wäre ein
   gemeinsamer serieller Zugriff für ganze Transaktionen und alle Zugriffe
   auf diese Verbindung, außerhalb des MainActors. Für unabhängige Leser
   kommt alternativ eine eigene Leseverbindung infrage.
   **Test** – Nach dem ersten Fund den Schreiber anhalten, parallel lesen,
   dann durch einen ungültigen zweiten Fund zurückrollen. Kein Leser darf
   den ersten Fund sehen. Bei Erfolg muss der ganze Bereich sichtbar sein.

2. **Laufabschluss eindeutig melden.** Beide Speicherabläufe unterdrücken
   mit `try?` einen Fehler beim Eintragen von Abbruch oder Fehlschlag.
   Ein Lauf könnte als laufend stehen bleiben. Außerdem prüft
   `ScanViewModel.startScan` nach erfolgreicher Rückkehr erneut auf Abbruch.
   Stop zwischen bestätigtem Abschluss und GUI-Fortsetzung könnte den
   gespeicherten Erfolg als unvollständig darstellen. Abschlussfehler neben
   dem ursprünglichen Fehler melden und den bestätigten Status übernehmen.
   **Test** – Schreibfehler und zusätzlich fehlschlagendes `finish` simulieren.
   Separat Stop unmittelbar nach erfolgreichem `finish` auslösen und GUI
   und Datenbank vergleichen.

3. **Teillieferungen begrenzen und vollständig zuordnen.**
   [RangeExecutor](../Sources/Core/Search/RangeExecutor.swift) liefert über
   einen unbegrenzten Stream. [EulerCore](../Sources/Core/API/EulerCore.swift)
   verarbeitet Ergebnisse nacheinander. Häufigere Lieferungen könnten bei
   langsamer Ablage beliebig auflaufen. Vor der Umstellung den Produzenten
   bei vollem Puffer warten lassen. Keine Ergebnisse verwerfen.
   `StoredCheck` summiert Kantenanzahlen und setzt disjunkte Teile voraus.
   **Test** – Langsamen Schreiber, vertauschte Teile, Duplikat mit gleich
   großer Lücke und Stop bei vollem Puffer prüfen. Speicher muss begrenzt
   bleiben, eine lückenhafte Prüfung darf nie als vollständig zählen.

## Beispiel für die Ablage [CA]

Ein Paket von 1 bis 1.000 liefert 1–400, 401–700 und 701–1.000. Nach zwei
Lieferungen kann das Cockpit 700 berechnete Kanten zeigen. Hat die Datenbank
erst 1–400 bestätigt, darf eine Fortsetzung nur diese 400 überspringen.

Den Puffer pro Lauf in `StoredSearch` unmittelbar vor `record` halten.
Berechnete Teile separat melden und die bisherige Zusage von `deliver`
erhalten. Bei Stop zuerst die Produktion beenden, dann vollständig empfangene
Teile sichern und zuletzt den Lauf abschließen. Nach einem Absturz bleiben
unbestätigte Teile offen. Für die Prüfung bleibt `StoredCheck` zuständig.
Ist 1–1.000 ein Bestandsbereich, ergeben 700 Kanten noch keine Prüfung.
Bestandsgrenzen und frühere Prüfhistorie bleiben erhalten.

## Was warten kann

- `CheckViewModel.prepare` liest bei Änderungen auf dem MainActor Bereiche
  und baut bei Automatik mehrfach einen Prüfplan. Zuerst eine Auswahl für
  Abstimmung und Startkonfiguration wiederverwenden. Bei Hintergrundabfragen
  veraltete Antworten anhand von Datenbank, Reihe und Eingabestand verwerfen.
  Mit fragmentierter Reihe und schnellem Wechsel zwischen offen und allen
  Bereichen testen. Bei einer gemeinsamen Zugriffssperre vorher sicherstellen,
  dass die GUI auf keinen Schreiber warten muss.
- `ScanView` hat bereits Teilansichten. Für einen gemeinsamen Laufcontroller
  oder eine Aufteilung von `SQLiteStore` allein nach Dateigröße fehlt ein
  konkreter Nutzen. Zuerst die Transaktionsgrenze klären.

## Nachweise und Grenzen

Zehn gezielte Xcode-Testfälle zu gemeinsamem Prüfauftrag, Stop, Neustart,
Fortsetzung, Prüfauswahl, Teilabdeckung und Tabellenpuffer bestanden.
Ein isolierter SQLite-Versuch im WAL-Modus zeigte vor Rollback auf der
Schreibverbindung einen Fund, auf der zweiten Verbindung keinen. Danach
sahen beide null. Das belegt die Sichtbarkeit in SQLite. Die möglichen
Zeitabläufe in der App wurden beim Lesen des Codes erkannt und bislang
nicht gezielt in der GUI reproduziert.
