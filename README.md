# EulerZiegel

Ein freies Forschungs‑ und Hobbyprojekt rund um Mathematik und Swift. Im Mittelpunkt stehen Neugier, Experimente und das saubere Umsetzen von Ideen – ohne Produktdruck.

## Warum dieses Projekt?

Ich verbinde meine Freude an Mathematik und Programmierung mit dem Entdecken. Ziel ist eine kompakte Swift‑Implementierung, die das Rechnen und Visualisieren von Euler‑Ziegeln (auf Basis pythagoräischer Tripel) ermöglicht – als Spielwiese für Ansätze, Performance und Tooling (Xcode, Swift, KI).

## Überblick

- Start über die Kommandozeile; eine einfache SwiftUI‑Ansicht folgt später.
- Trennung von Berechnung, Datenmodell und Darstellung.
- Iteratives Vorgehen: erst lauffähig, dann gezielt optimieren.

## Ziele

- Zunächst: Suche bis ca. 10.000 (schnell und nachvollziehbar).
- Später: sehr große Suchräume, Methoden vergleichen.
- Brute Force vs. optimierte Verfahren (primitive Tripel, Skalierung, Filter).

## Methoden (Kurzfassung)

1) Brute Force  
   Erzeugt alle relevanten Tripel/Dreikreise bis zur Grenze. Einfach, aber rechenintensiv.

2) Optimiert  
   Primitive Tripel identifizieren (z. B. über m–n / i–j), skalieren und kombinieren.  
   Speicherung/Lookup in `Array`/`Set` (später ggf. Core Data).

3) Offen für Alternativen  
   Weitere mathematische Ansätze sind willkommen. Ideen/Links gern als „Research“-Issue.

## Nutzung

- CLI ist der aktuelle Fokus (schnell testbar, skriptbar).
- GUI dient später der Visualisierung (SwiftUI).

## Projektziele

- Mathematisches Interesse: Arbeit mit pythagoräischen Tripeln und dem Euler‑Ziegel.  
- Lernen von Softwareentwicklung & Projektmanagement mit Swift/Xcode.  
- Sauberer Umgang mit Dokumentation (Markdown), Git und Versionierung.  
- Experimentelles Forschungsprojekt – Fokus auf den Lernprozess, nicht auf ein Produkt.

## Richtlinien & Begriffe
- Richtlinien für den KI‑Assistenten: siehe [Assistant-Guide](docs/Assistant-Guide.md)
- Begriffe/Namenskanon: siehe [Glossar](docs/Glossar.md)
- Aktueller Arbeitsstand und nächste Schritte: siehe [ProjectNotes](docs/ProjectNotes.md)
- Bisherige Änderungen und Entscheidungen: siehe [Changelog](CHANGELOG.md)
