# Ergebnisablage – nach Abschluss oder während des Laufs [VI]

Entwurf. Die Einplanung steht unter [Nächstes](../ProjectNotes.md#nächstes).

**Ziel**

Jeder Lauf soll wählen können, wann seine Ergebnisse dauerhaft in die
Ablage gelangen. Das gilt für alle drei Laufarten: neue Ziegel suchen,
Bestand prüfen und erneut prüfen (`recheck`).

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
Fehlerfälle und das Pufferbeispiel stehen im [Architekturcheck](../Architekturcheck.md).

**Umfang**

Beide Modi verwenden denselben Puffer, nur mit anderer Schreibregel.
Gewählt wird je Lauf, wie heute die Ablage. Ein Profilfeld kommt nicht
hinzu, die Ablage bleibt außerhalb des Profils.

| | Nach Abschluss | Während des Laufs |
|---|---|---|
| Puffer | sammelt den ganzen Lauf, keine Frist | Frist, z. B. 10–60 s |
| Pause | schreibt nichts | schreibt den Rest |
| Ende und Stop | Entscheidung: verwerfen, speichern, erweitern | schreibt den Rest |
| Absturz | alles Ungespeicherte verloren | nur der Rest seit dem letzten Schreiben |

Entscheidungen von [VI] am 20.12.2026:

- **Erweitern** setzt denselben Lauf fort. Beispiel: Ein Lauf beginnt bei
  der kleinsten Kante 100.000 und wird danach ab 10.000 ergänzt. Beim
  Speichern werden benachbarte Bereiche desselben Laufs zusammengefasst.
- **Speichern** übernimmt nur die noch fehlenden Bereiche. Hat ein anderes
  Fenster oder ein CLI-Prozess inzwischen einen Teil abgelegt, bleibt dieser
  unverändert. Das gilt auch beim Erweitern und für alle drei Laufarten.
- **Pause** schreibt im Modus „nach Abschluss“ nichts. Entschieden wird am Ende.
- **App beenden** mit ungesichertem Lauf fragt nach.
- **Speicher:** Keine künstliche Obergrenze, die Grenze ist der Arbeitsspeicher.
  Die Ergebnisdaten sind klein. Eine Warnung erscheint nur dort, wo man sie
  intuitiv erwartet.

**Vorgehen [CA]**

1. `deliver` in „berechnet“ und „gesichert“ trennen. Die GUI zeigt
   Berechnetes sofort, `Coverage` zählt nur Gesichertes.
2. Den Puffer aus dem Versuch nach `Storage` übernehmen und für
   `StoredSearch` und `StoredCheck` gemeinsam nutzen. Die Schreibregel wird
   einmal je Lauf gewählt: Frist oder erst nach Entscheidung.
3. Speichern nach Abschluss gegen den aktuellen Bestand abgleichen und nur
   fehlende Bereiche schreiben. Erweitern als Fortsetzung desselben Laufs
   mit zusätzlicher Auswahl umsetzen.
4. CLI: eine Fortschrittszeile mit Kanten, Treffern, Rate und Restzeit,
   am Ende eine Zusammenfassung. Funde nicht mehr laufend ausgeben, sondern
   optional am Ende oder als Export. Für „nach Abschluss“ eine Vorgabe wie
   `--am-ende speichern|verwerfen` oder nur den Modus „während des Laufs“
   anbieten. Offen [CA].
5. GUI: In der Aktivitätsanzeige berechnet und gesichert getrennt zeigen.
   „Nach Abschluss“ mit deutlichem Hinweis „nicht gesichert“ und
   Entscheidungsdialog am Ende. „Während des Laufs“ mit dezenter Anzeige
   wie „zuletzt gesichert vor 8 s“.

**Prüfung**

- Verwerfen lässt die Ablage unverändert. Speichern ergibt denselben Bestand
  wie ein Lauf mit sofortiger Ablage, aber weniger Bereiche.
- Erweitern von 100.000 auf 10.000 im selben Lauf ergibt einen
  zusammenhängenden Bestand ohne Lücken und Doppelzählung.
- Ein parallel abgelegter Teilbereich bleibt beim Speichern unverändert.
  Der Rest wird ergänzt.
- Pause, Stop, Absturz und Beenden der App verhalten sich je Modus wie
  in der Tabelle. Alle drei Laufarten sind geprüft.
