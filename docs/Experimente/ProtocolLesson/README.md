# Swift-Protokolle für Suchwege und Add-ons

[ProtocolLesson.swift](ProtocolLesson.swift) vergleicht generische Filter
mit einer Auswahl zur Laufzeit über `any`. [CapabilityLesson.swift](CapabilityLesson.swift)
zeigt, wie die Protokollkonformität eines Suchwegs die verfügbaren Funktionen festlegt.
Die ursprüngliche Messung steht im [Forschungslog vom 12. Dezember 2026](../../Forschungslog.md#2026-12-12--generisch-gegen-existenziell-lernbeispiel).

## Aufruf

Die beiden Beispiele sind eigenständige Programme. Im Projektstamm jeweils
einzeln übersetzen und starten.

```sh
swiftc -O -parse-as-library docs/Experimente/ProtocolLesson/ProtocolLesson.swift -o /tmp/lesson
/tmp/lesson
swiftc -parse-as-library docs/Experimente/ProtocolLesson/CapabilityLesson.swift -o /tmp/capabilities
/tmp/capabilities
```
