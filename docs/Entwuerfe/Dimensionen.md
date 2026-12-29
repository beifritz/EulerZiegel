# GUI: „Dimensionen“ – gefundene Euler-Ziegel begreifbar machen [VI]

Entwurf. Die Einplanung steht im [Backlog](../ProjectNotes.md#backlog). Stand M20 (F21): Der Bereich
zeigt nur noch den gewählten Ziegel als Skizze mit Kanten, Flächendiagonalen, Maßen und einem
Volumenvergleich; Sammlung, Würfelkante und Größenleiter sind entfallen.

**Ziel**

Jemand, der neben dem Scanner sitzt, soll ohne mathematische Vorkenntnisse
verstehen, wie groß ein Fund wäre. Zwei Fragen führen durch die Darstellung.
Wie groß wäre dieser eine Ziegel? Wie viel Platz nähmen alle Ziegel dieses
Laufs zusammen ein, wenn man ihr Material zu einem Würfel formen könnte?

Die Kantenzahlen sind einheitenlos. Erst der frei gewählte Maßstab macht
daraus ein Gedankenexperiment. Bei 1 mm je Kanteneinheit wird aus dem
Ziegel (240, 117, 44) ein handlicher Quader von 24 × 11,7 × 4,4 cm mit
rund 1,24 Litern Volumen. Beim Fund (99.988.560, 58.793.931, 2.868.580)
wäre allein die längste Kante fast 100 km lang. Der Vergleich soll diese
Spanne anschaulich machen, auch wenn man die Zahlen nicht mitliest.

**Voraussetzungen**

[Anleitung](../Anleitung.md) und die Übernahme der Pakete in `ScanViewModel` lesen.
`ScanView`, `CoreActivityView`, die Ziegelliste und ihre Detailansicht
auf geeignete Einbauorte prüfen. Die folgenden Details sind ein Vorschlag
[CA] für den ersten Schritt.

**Umfang**

- Im Scan eine einklappbare Sektion „Dimensionen“ unter der Core-Anzeige
  vorsehen. Die Bedienelemente im Core-Kopf müssen in kleinen Fenstern erreichbar bleiben.
  Die Anzeige funktioniert auch ohne Datenbank und ohne Fortschritts-Add-on.
- „Einzelziegel“ folgt dem zuletzt übernommenen Treffer, bis der Nutzer
  einen Ziegel in der Tabelle auswählt. Die Auswahl hat Vorrang, auch wenn
  neue Pakete eintreffen. Nach Abwahl wieder dem letzten Treffer folgen.
  Bei parallelen Paketen bestimmt die Empfangsreihenfolge den letzten Fund.
- „Sammlung“ umfasst alle übernommenen Treffer des aktuellen Scans,
  unabhängig von Tabellenseite und Sortierung. Bei einem gespeicherten
  Scan zählen nur neue Funde. Keine alten Bestände oder Prüftreffer addieren.
- Maßstab sichtbar und umschaltbar, zunächst 1 mm je Kanteneinheit.
  Auswahl von nm, µm, mm, cm und m. Ein Wechsel aktualisiert beide Ansichten
  sofort und lässt Suchprofil, laufende Suche und gespeicherte Daten unberührt.
- Später denkbar sind eine maßstäbliche 3D-Ansicht mit Vergleichsobjekt,
  der Vergleich zweier Ziegel und Auswertungen je Reihe, Tabellenauswahl
  oder über alle eindeutigen Ziegel der Datenbank. Diese Erweiterungen
  bleiben außerhalb des ersten Schritts.

**Vorgehen**

1. Je übernommenem Paket einmal Volumensumme, letzten Treffer und
   volumenmäßig größten Ziegel aktualisieren. An der Übernahme in
   `pendingRows` ansetzen. Beim Übertragen nach `allRows` nicht erneut
   zählen. Keine Berechnungen in den Suchschleifen oder pro Timer-Tick.
   Core, CLI und Datenbankschema bleiben unverändert.
2. In Kanteneinheiten rechnen. Für die Anzeige alle drei Faktoren vor
   der Multiplikation in `Double` umwandeln, da das Produkt den Bereich
   von `Int` überschreiten kann. Längen mit dem Maßstab multiplizieren,
   Volumina mit dessen dritter Potenz. Die Kubikwurzel des Gesamtvolumens
   liefert die Kantenlänge des gleich großen Würfels. Passende Einheiten
   und regionale Zahlenformate verwenden. Erst bei der Ausgabe runden.
3. Im Einzelbild einen proportionalen Quader mit den drei Kantenlängen,
   Volumen und einem vertrauten Vergleich zeigen. In der Sammlung Anzahl,
   Gesamtvolumen, größten Ziegel und Würfelkante zeigen. Eine kurze Aussage
   wie „Das entspricht etwa 3 Badewannen“ soll für sich verständlich sein.
   Gleicher Rauminhalt bedeutet weder gleiche Form noch gleiche Länge.
4. Eine nach Volumen geordnete Reihe von Vergleichsobjekten aufbauen,
   etwa Zuckerwürfel, Literkarton, Badewanne, Auto, Haus, Schwimmbecken,
   Pyramide, Kubikkilometer, Berg, Mond und Erde. Je Objekt Bezugsvolumen,
   Definition und Quelle oder nachvollziehbare Modellmaße dokumentieren.
   Bei Auto und Haus den umschließenden Quader ausdrücklich benennen.
   Schätzungen kennzeichnen. Bei unklarer Bezugsgröße lieber einen
   definierten Vergleichswürfel einsetzen.
5. Letzten erreichten und nächsten Meilenstein mit Symbol und Namen zeigen.
   Dazu den Anteil am nächsten Objekt als linearen Prozentwert ausgeben.
   Eine Übersicht über viele Größenordnungen darf logarithmisch sein,
   sofern sie als solche erkennbar ist. Unterhalb des ersten und oberhalb
   des letzten Objekts sinnvolle Vergleiche anbieten. Bei mehreren Sprüngen
   in einem Paket direkt den aktuellen Stand zeigen. Optional den neuen
   Meilenstein kurz hervorheben, bei Maßstabswechsel keine Fundmeldung.

**Prüfung**

- Noch kein Fund, erster Fund, mehrere Pakete in wechselnder Reihenfolge,
  Sortieren, Blättern, Auswahl und Abwahl prüfen. Stop behält den Teilstand,
  ein neuer Scan beginnt leer. Zwei Fenster dürfen Funde nicht doppelt zählen.
- Für (240, 117, 44) bei 1 mm exakt 1.235.520 mm³ vor der Anzeige-Rundung
  erwarten. Wechsel auf 1 cm verzehnfacht die Längen und vertausendfacht
  das Volumen. Der große Beispielfund ergibt bei 1 mm rund 16.863,58 km³.
- Sehr große Kanten, exakte Schwellen, übersprungene Meilensteine und
  Rückwechsel des Maßstabs testen. Rechenlogik mit Swift Testing absichern.
  Vorschauen für leere, kleine und astronomische Größen sowie schmale
  Fenster prüfen. Vergleiche müssen auch ohne Farbe verständlich sein.
