#!/bin/bash
# Aus dem Projektverzeichnis in ein eigenes, leeres Ausgabeverzeichnis bauen.
set -euo pipefail
out=${1:?Ausgabeverzeichnis fehlt}
mkdir -p "$out"
exp=docs/Experimente/WorkerzeitAblage
gui=Sources/GUI/EulerZiegelApp
flags=(-O -whole-module-optimization -parse-as-library -swift-version 6 -module-cache-path "$out/cache")
# Nur die temporäre Modulkopie bekommt den alternativen Einstieg.
sed 's/public static func forEachBatch(/public static func fixedBatches(/' Sources/Core/API/EulerCore.swift > "$out/EulerCore.swift"
swiftc "${flags[@]}" -module-name EulerZiegelCore -emit-module -emit-library \
    $(git ls-files 'Sources/Core/*.swift' | grep -v '/EulerCore.swift$') \
    "$out/EulerCore.swift" "$exp/Takt.swift" -o "$out/libEulerZiegelCore.dylib" \
    -emit-module-path "$out/EulerZiegelCore.swiftmodule" -Xlinker -install_name -Xlinker @rpath/libEulerZiegelCore.dylib
swiftc "${flags[@]}" -I "$out" -L "$out" -lEulerZiegelCore -Xlinker -rpath -Xlinker @executable_path \
    Sources/Configuration/*.swift $(ls Sources/Storage/*.swift | grep -v '/StoredSearch.swift$') \
    "$exp/StoredSearch.swift" "$gui"/{Scan/ScanViewModel,Store/StoreViewModel,Check/CheckViewModel,Shared/CalibrationSession}.swift \
    "$exp/Versuch.swift" "$exp/Puffer.swift" "$exp/Ablage.swift" -o "$out/versuch"
