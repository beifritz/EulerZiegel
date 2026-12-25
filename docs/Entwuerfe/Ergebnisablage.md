# Ergebnisablage – nach Abschluss oder während des Laufs [VI]

Entwurf. Die Einplanung steht in den [Meilensteinen](../ProjectNotes.md#meilensteine). M2 ist mit Version 0.20.0, M3 mit Version 0.21.0 abgeschlossen.

**Ziel**

Jeder Lauf soll wählen können, wann seine Ergebnisse dauerhaft in die
Ablage gelangen. Das gilt für alle drei Lauftypen: Suchlauf, Prüflauf
und Nachprüfung.

- **Nach Abschluss:** Der Lauf rechnet und hält seine Ergebnisse. Am Ende
  wird entschieden: verwerfen, speichern oder den Bereich erweitern.
- **Während des Laufs:** Für Langzeitläufe werden die Ergebnisse ruhig im
  Hintergrund weggeschrieben.

In beiden Fällen zeigt die CLI nur, dass der Lauf lebt und wie weit er ist.
Die GUI passt ihre Aktivitätsanzeige an den gewählten Modus an.

**Voraussetzungen**

Der [Schreibpuffer im Workerzeit-Versuch](../Experimente/WorkerzeitAblage/README.md#zeitgesteuerter-schreibpuffer)
zeigt, dass eine frühe Anzeige keine sofortige Ablage erfordert. Mit einer
Frist von 10 s sank die Zahl der Bestandsbereiche um den Faktor 10 bis 12.
Fehlerfälle und das Pufferbeispiel stehen im [Architekturcheck](../Experimente/WorkerzeitAblage/Architekturcheck.md).

**Umfang**

Beide Modi verwenden denselben Puffer, nur mit anderer Schreibregel.
Gewählt wird je Lauf, wie heute die Ablage. Ein Profilfeld kommt nicht
hinzu, die Ablage bleibt außerhalb des Profils.

| | Nach Abschluss | Während des Laufs |
|---|---|---|
| Puffer | sammelt den ganzen Lauf, keine Frist | Frist, z. B. 10–60 s |
| Pause | schreibt nichts | schreibt den Rest |
| Ende und Stop | speichern, verwerfen oder weiterrechnen (erweitern) | schreibt den Rest |
| Absturz | alles Ungespeicherte verloren | nur der Rest seit dem letzten Schreiben |

Entscheidungen von [VI] am 20.12.2026, Dokumentmodell und CLI bestätigt:

- **Erweitern** setzt denselben Lauf fort. Beispiel: Ein Lauf beginnt mit
  `minEdge` 100.000 und wird danach mit 10.000 ergänzt. Beim Speichern werden
  benachbarte Bereiche desselben Laufs zusammengefasst. Offen: `minEdge`
  ist die kleinste Kante c und bildet heute eine eigene Reihe. Eine kleinere
  `minEdge` enthält alle Funde der größeren. Zu klären ist, ob nur der
  Streifen 10.000 ≤ c < 100.000 nachgerechnet und wie er abgelegt wird.
  M3 erweitert nur um a-Bereiche, die `minEdge`-Frage wird später entschieden.
- **Speichern** übernimmt nur die noch fehlenden Bereiche. Hat ein anderes
  Fenster oder ein CLI-Prozess inzwischen einen Teil abgelegt, bleibt dieser
  unverändert. Das gilt auch beim Erweitern und für alle drei Lauftypen.
- **Pause** schreibt im Modus „nach Abschluss“ nichts. Entschieden wird am Ende.
- **App beenden** mit ungesichertem Lauf fragt nach.
- **Laufdaten:** Der Lauf-Eintrag entsteht erst beim Speichern. Verworfene Läufe
  hinterlassen nichts in der Ablage. Messwerte daraus nur über Forschungslog
  oder Experiment.
- **CLI:** nur Ablage während des Laufs (`--store`) oder keine Ablage.
- **Speicher:** Keine künstliche Obergrenze, die Grenze ist der Arbeitsspeicher.
  Die Ergebnisdaten sind klein. Eine Warnung erscheint nur dort, wo man sie
  intuitiv erwartet.

**Vorgehen [CA]**

1. Meilenstein M2 (erledigt in 0.20.0): Meldungen „berechnet“ und „gesichert“ trennen, den
   Puffer nach `Storage` übernehmen. Die GUI zeigt Berechnetes sofort,
   `Coverage` zählt nur Gesichertes. Anzeige „zuletzt gesichert vor 8 s“.
2. Meilenstein M3: Ein Lauf ohne Ablage verhält sich wie ein ungesichertes
   Dokument. Hinweis „nicht gesichert“, Sichern mit ⌘S, Nachfrage beim
   Beenden. Verwerfen heißt nicht speichern. Kein eigener Dialog mit drei Wegen.
3. Speichern gleicht mit dem aktuellen Bestand ab und schreibt nur fehlende
   Bereiche. Erweitern setzt denselben Lauf mit zusätzlicher Auswahl fort.
4. CLI: nur `--store` (während des Laufs) oder ohne Ablage. Kein Modus
   „nach Abschluss“, keine Rückfrage. Eine Fortschrittszeile mit Kanten,
   Treffern, Rate und Restzeit, am Ende eine Zusammenfassung.

**Prüfung**

- Verwerfen lässt die Ablage unverändert. Speichern ergibt denselben Bestand
  wie ein Lauf mit sofortiger Ablage, aber weniger Bereiche.
- Erweitern von 100.000 auf 10.000 im selben Lauf ergibt einen
  zusammenhängenden Bestand ohne Lücken und Doppelzählung.
- Ein parallel abgelegter Teilbereich bleibt beim Speichern unverändert.
  Der Rest wird ergänzt.
- Pause, Stop, Absturz und Beenden der App verhalten sich je Modus wie
  in der Tabelle. Alle drei Lauftypen sind geprüft.
