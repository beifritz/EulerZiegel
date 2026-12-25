# Architekturcheck vor der Workerzeit

Ausgangsstand 806d581 auf develop. Die Empfehlungen [CA] betreffen die geplante
Lieferung von Teilergebnissen während eines laufenden Arbeitspakets.

## Wer steuert und wer bestätigt?

| Lauf | GUI | CLI | Wann zählt das Ergebnis? |
| --- | --- | --- | --- |
| Freier Scan | `ScanViewModel` nimmt Lieferungen an und bündelt Tabellenupdates. | `CLIController` wertet Core-Lieferungen direkt aus. | Mit der Berechnung. Es gibt keine dauerhafte Bestätigung. |
| Gespeicherter Scan | `ScanViewModel` zeigt die gelieferten Bereiche an. | `CLIController` zählt dieselben Lieferungen. | `StoredSearch.run` ruft erst `record`, dann `deliver` auf. |
| Prüfung | `CheckViewModel` trennt laufende Berechnung und Prüfergebnis. | `CLIController.runCheck` zählt bestätigte Prüfungen. | `StoredCheck.run` meldet per `onBatch` den Fortschritt. Erst nach vollständigem Bestandsbereich, Vergleich und `record` folgt `deliver`. |

[GUI](../../../Sources/GUI/EulerZiegelApp/) und [CLI](../../../Sources/CLI/CLIController.swift)
haben unterschiedliche Aufgaben bei Anzeige und Abbruch. Die gemeinsame
Fachlogik liegt bereits in [StoredSearch](../../../Sources/Storage/StoredSearch.swift)
und [StoredCheck](../../../Sources/Storage/StoredCheck.swift).

Die Fenster teilen sich Scan und `StoreViewModel` mit Datenbank und Prüfauftrag.
Die Navigation bleibt pro Fenster lokal. `ScanMode.start` prüft auf dem MainActor
die Belegung vor dem Start. Ein zweites Fenster kann den laufenden Auftrag
aufrufen und stoppen. Es kann keinen zweiten Lauf parallel starten.
Beim freien Scan gibt Stop den Neustart sofort frei. Laufkennung und Revision
schützen die Anzeige vor verspäteten Ergebnissen, während die alte Rechnung
noch auslaufen kann. Bei Datenbankläufen bleibt die Sperre bis zum Neuladen
bestehen. Neue Einstiegspunkte müssen dieselbe Startprüfung verwenden.

## Absicherung der Ablage

- [SQLiteStore](../../../Sources/Storage/SQLiteStore.swift) schützt die Verbindung
  mit einer rekursiven Sperre. Sie umfasst die Transaktion von BEGIN bis
  COMMIT oder ROLLBACK sowie die Statusänderung samt `sqlite3_changes`.
  Leser derselben Verbindung warten auf den Abschluss. Andere Verbindungen
  behalten die Sicht ihres SQLite-Snapshots.
- `CheckViewModel` erstellt den Prüfplan außerhalb des MainActors. Datenbank,
  Revision und Eingaben müssen bei der Übernahme noch passen. Die Automatik
  verwendet die gelesene Auswahl für die endgültige Paketverteilung weiter.
- Beide Lauftypen schreiben den Endstatus einmal über `SQLiteStore.complete`.
  Schlägt das bei einem bereits fehlgeschlagenen Lauf fehl, bleiben beide
  Ursachen sichtbar. In der Datenbank kann der Eintrag dann weiterhin als
  laufend erscheinen. Ein später Stop überschreibt keinen bestätigten Erfolg.

## Vor der Integration der Workerzeit [CA]

**Teillieferungen begrenzen und vollständig zuordnen.**
[RangeExecutor](../../../Sources/Core/Search/RangeExecutor.swift) liefert über
einen unbegrenzten Stream. [EulerCore](../../../Sources/Core/API/EulerCore.swift)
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

- `ScanView` ist nach Bereichen aufgeteilt (`ProfilePane`, `CorePane`, `BricksPane`,
  Laufsteuerung in `RunControls.swift`). Für einen gemeinsamen Laufcontroller
  oder eine Aufteilung von `SQLiteStore` allein nach Dateigröße fehlt ein
  konkreter Nutzen.

## Nachweise und Grenzen

Ein isolierter SQLite-Versuch im WAL-Modus zeigte vor Rollback auf der
Schreibverbindung einen Fund, auf der zweiten Verbindung keinen. Danach
sahen beide null. `isolatedTransaction` testet die Sperre mit einem parallelen
Leser für Commit und Rollback. `rejectsInvalidBatch` prüft das Zurückrollen
eines gültigen und eines ungültigen Fundes im selben Paket.

`failedCompletion` erzwingt beide Schreibfehler per SQLite-Trigger.
`lateStop` löst Stop beim Neuladen nach dem Commit aus. `sharedCheck` und
`editingCheckRanges` prüfen die gemeinsame Steuerung und wechselnde Auswahl
auf Ebene der Ansichtsmodelle. Eine manuelle Bedienprobe mit zwei Fenstern
ist davon getrennt.
