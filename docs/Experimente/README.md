# Experimente

Die folgenden 26 Experimente sind nach Fragestellung gruppiert. Jeder Link
führt zur Auswertung oder zur Anleitung mit den zugehörigen Dateien.
Das [Forschungslog](../Forschungslog.md) ordnet die Ergebnisse zeitlich ein.
Messwerte beziehen sich auf die jeweils beschriebenen Builds und Rechner.

## Suchverfahren und Zahlentheorie

- [Gauß und Flächenerzeuger](Gauss/README.md) untersucht primitive Ziegel und vergleicht die Laufzeiten mit Euklid.
- [Gauß direkt](GaussDirekt/README.md) prüft, wie sich die Suche ohne Seitenpaartabelle auf Laufzeit und Speicher auswirkt.
- [Flächenpaare](LegPairFlaechen/README.md) untersucht die drei Flächen eines Ziegels und ihre Teilbarkeit.
- [Dynamische Unterkante](DynamischeUnterkante/README.md) prüft untere Schranken für die Partner einer Kante.
- [Diagonalabstände](Diagonalabstaende/README.md) untersucht die Abstände 1 bis 14 mit demselben Prüfskript.
- [Unterkante bei Brute Force](UnterkanteBruteForce/README.md) vergleicht die Suche mit verschiedenen Schranken.
- [Suchraumanalyse](Suchraumanalyse/README.md) zählt Suchraum und Prüfschritte je Suchweg und rechnet daraus Laufzeiten hoch.
- [Teilerverfahren](Teilerverfahren/README.md) bestimmt die dritte Kante aus den Teilern eines Kantenquadrats; C++-Prototyp, Sprachvergleich und Suchweg `divisor/direct` (übernommen mit 0.55.0).

## Laufzeit und Arbeitsverteilung

- [Lange Läufe](LangeLaeufe/README.md) vergleicht Task-Priorität, CPU-Zeit, Lieferabstände und parallele Xcode-Builds.
- [iMac14,2](iMac14-2/README.md) vergleicht Brute-Force-Filter und Workerzahlen bis Kante 1.000.000.
- [Laufzeitniveaus bei Euklid SidePairs](EuclidSidePairsLaufzeitniveaus/README.md) dokumentiert Schwankungen bei vergleichbaren Läufen.
- [A/B-Vergleich der Add-ons](EuclidAddOnVergleich/README.md) vergleicht zwei Release-Versionen der CLI.
- [Fortschritt bei Euklid SidePairs](EuclidFortschritt/README.md) untersucht die Kosten der Fortschrittsmeldungen.
- [Laufabstimmung](Laufabstimmung/README.md) vergleicht Workerzahlen und Paketgrößen je Suchweg.
- [Paketzeit und Kantenlage](PaketzeitKantenlage/README.md) schätzt die Rechenzeit von Brute-Force-Paketen.
- [Workerzeit](Workerzeit/README.md) untersucht die Lieferung vollständiger Teilbereiche in einem festen Takt.
- [Workerzeit und Ablage](WorkerzeitAblage/README.md) vergleicht sofortige und gepufferte Speicherung mit GUI-Modell und SQLite.
- [Paketzeiten](Paketzeiten/README.md) zeigt Ziegel/s und Kanten/s je Suchweg über der größten Kante (übernommen).

## Architektur, Ablage und Tests

- [App-Name](AppName/README.md) benennt die App wie das Projekt und legt die CLI dafür nach `Contents/Helpers`.
- [Add-ons](Addons/README.md) untersucht die Laufzeitkosten optionaler Suchfunktionen.
- [Add-on-Module](AddonModules/README.md) untersucht gemeinsame Fähigkeiten der Suchwege.
- [Swift-Protokolle](ProtocolLesson/README.md) zeigt generische Filter und Fähigkeiten anhand zweier ausführbarer Beispiele.
- [Datenspeicherung](Datenspeicherung/README.md) behandelt die Identität von Reihen, Bereichsabdeckung und Wiederaufnahme.
- [Ablage als Verwaltung von Aussagen](AblageAussagen/README.md) setzt freie Bereichsgrenzen, Funde an `a` und eindeutige Reihen im Schema um.
- [Dauerlauf](Dauerlauf/README.md) prüft Pause, Abbruch mit `kill -9` und Neustart der CLI gegen einen Kontrolllauf.
- [Testabdeckung](CoverageZweige/README.md) vergleicht die von Tests und CLI erreichten Quellbereiche.
