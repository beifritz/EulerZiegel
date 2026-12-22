# Euklid SidePairs mit einzelnen Add-ons

Das [Messskript](ab-messung.py) startet zwei Release-CLIs abwechselnd und
vergleicht die Mediane je Suchweg. Der historische Vergleich zwischen
v0.5.0 und develop steht im [Forschungslog vom 15. Dezember 2026](../../Forschungslog.md#2026-12-15--euklid-sidepairs-nach-einzelnen-add-ons).

## Aufruf

Beide Release-CLIs vorher bauen. Der Skriptkopf beschreibt die Vorbereitung
mit zwei Git-Arbeitsverzeichnissen. Im Projektstamm die Pfade anpassen und
jede zu vergleichende Optionsfolge als ein Argument übergeben.

```sh
python3 docs/Experimente/EuclidAddOnVergleich/ab-messung.py \
  --alt /tmp/ez-alt-build/Build/Products/Release/eulerziegel \
  --neu /tmp/ez-neu-build/Build/Products/Release/eulerziegel \
  "--algo euclid --mode side-pairs"
```

Vor einem Vergleich die unterstützten CLI-Optionen beider Stände prüfen.
