# Forschungsprojekt „Blumenstrauß“ – Euler-Ziegel als Richtungen [VI]

Entwurf. Die Einplanung steht im [Backlog](../ProjectNotes.md#backlog).

**Ziel**

Wie viel von einem Euler-Ziegel steckt schon in den Richtungen seiner drei
Flächenpaare? Lässt sich aus ihrem Zusammenspiel die Form eines Ziegels erkennen
und vielleicht sogar erzeugen, bevor wir seine Kantenlängen kennen?

Das Bild von [VI] ist ein Blumenstrauß. Alle Ziegel gehen als Vektoren vom
selben Ursprung aus. Jeder Stiel steht für eine Richtung im Raum. Betrachtet
man einen einzelnen Stiel von drei Seiten, sieht man seine Projektionen auf
die Koordinatenebenen, also die drei `LegPair` eines `Brick`. Wie hängen diese
drei Richtungen zusammen? Was sieht man, wenn man viele Stiele nach ihrer
Richtung ordnet und einzelne Winkelbereiche herausgreift?

Der Reiz liegt darin, geometrisch zu denken und exakt mit ganzen Zahlen und
Brüchen zu rechnen. Winkel vergleichen, ohne Winkel auszurechnen. Richtungen
auf eine gemeinsame Fläche bringen, ohne jeden Vektor auf Länge eins zu teilen.

**Voraussetzungen**

Mit einem Ziegel und Papier beginnen. Danach die [Flächenanalyse](../Experimente/LegPairFlaechen/README.md)
und die primitiven Ziegel aus `Daten/dev.sqlite` als Vergleichsbestand verwenden.
Begriffe wie projektive Koordinaten, rationale Trigonometrie und gaußsche
ganze Zahlen jeweils am Beispiel erklären, sobald sie eine Frage beantworten.

**Umfang**

Eigenständiges, in Etappen teilbares Experiment. Den Zeitpunkt legt [VI] fest.
Die laufende Reihenfolge für Core, GUI und CLI bleibt davon unberührt.
Zunächst außerhalb der produktiven Suche arbeiten. Eine Visualisierung oder
ein neuer Suchweg kann später aus den Erkenntnissen entstehen.

**Vorgehen**

Vorschlag [CA] für die Untersuchung.

1. **Drei Flächen, ein Ziegel.** Für `(240, 117, 44)` die Paare `(a,b)`,
   `(a,c)` und `(b,c)` auf ihre Grundformen `(80,39)`, `(60,11)` und
   `(117,44)` kürzen. Die Faktoren 3, 4 und 1 zunächst beiseitelegen.
   Wie lassen sich die gemeinsamen Kanten allein aus den Richtungen wiederfinden?
2. **Form vor Größe.** Die Steigungen `p = b/a`, `q = c/a` und `r = c/b`
   erfüllen `q = p · r`. Zwei bestimmen die dritte. Untersuchen, wann zwei
   pythagoräische Richtungen eine dritte pythagoräische Richtung liefern.
   Für einen gekürzten Bruch `u/v` muss `u² + v²` ein Quadrat sein. Aus
   `(1,p,q)` durch Beseitigen der Nenner und Kürzen mit dem ggT den
   primitiven Ziegel rekonstruieren.
3. **Den Strauß aufteilen.** Jeden Strahl durch die Ebene `a = 1` schneiden.
   Der Punkt `(b/a,c/a)` beschreibt seine Richtung exakt. So lassen sich
   Bereiche durch rationale Grenzen abstecken und per Kreuzmultiplikation
   prüfen. Für die gegenseitige Neigung zweier Strahlen auch das Verhältnis
   `|u × v|² / (|u|² · |v|²)` untersuchen. Es genügt, quadrierte Längen
   und Skalarprodukte zu kennen. Bei großen Zahlen Überläufe vermeiden.
4. **Muster prüfen.** Teilen sich Ziegel mit derselben primitiven Flächenrichtung
   bestimmte Linien oder Familien im Schnittbild? Häufungen und Lücken bei
   wachsenden Suchgrenzen vergleichen. Beachten, dass gleich große Flächen im
   Schnittbild unterschiedlich große Raumwinkel abdecken.
5. **Erzeuger untersuchen.** Die drei Richtungen auf ihre gaußschen Erzeuger
   zurückführen. Prüfen, ob sich die Verträglichkeit der Flächen schon an
   diesen Erzeugern erkennen lässt. Als offene Vertiefung untersuchen, was
   Quaternionen zur Beschreibung räumlicher Drehungen beitragen und welche
   Drehungen die drei ganzzahligen Flächendiagonalen erhalten.

**Prüfung**

- Einen Ziegel und mehrere Vielfache auf denselben Punkt abbilden. Für jeden
  Ziegel des Vergleichsbestands aus zwei Richtungen die dritte und alle drei
  primitiven Kanten exakt zurückgewinnen. Auch unverträgliche Paare testen.
- Prüfen, ob die Konstruktion selbständig Ziegel erzeugt oder lediglich bekannte
  Ziegel anders beschreibt. Einen möglichen Erzeuger für kleine Grenzen mit
  einer vollständigen Referenzsuche vergleichen.
- Beobachtungen, Gegenbeispiele und Beweise je Etappe getrennt festhalten.
  Eine ganzzahlige Raumdiagonale ist eine zusätzliche Frage und keine
  Voraussetzung für das Experiment.
