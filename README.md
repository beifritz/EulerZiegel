# EulerZiegel

Ein Projekt zur effizienten Berechnung und Darstellung von Euler-Ziegeln mit Swift.

## Projektübersicht

EulerZiegel implementiert numerische Berechnungen basierend auf Euler'schen Triplets und visualisiert diese als Ziegelmuster. Die Kernkomponenten sind:

- **EulerZiegel.swift:** Mathematische Berechnungen und Logik
- **TripletIterator.swift:** Iterator zur Erzeugung von Triplets
- **Brick.swift:** Datenmodell für einzelne Ziegel
- **ContentView.swift:** SwiftUI-basierte Darstellung
- **main.swift:** Einstiegspunkt und Steuerung
- **AppController.swift:** Steuerung der CLI (Textausgabe, Kommandozeilen-Argumente)

## Methoden & Architektur

- **Modulare Struktur:** Klare Trennung von Berechnung, Datenmodell und UI
- **Iterator Pattern:** `TripletIterator` generiert sequentielle Triplets
- **Model-View-ViewModel (MVVM):** UI-Komponenten sind von der Logik getrennt
- **Reaktive UI:** SwiftUI für dynamische Updates und Interaktivität

### Beispiel: Triplet Iterator

```swift
struct TripletIterator: IteratorProtocol {
    mutating func next() -> (Int, Int, Int)? {
        // Generierung des nächsten Triplets
    }
}

