#!/bin/bash
set -euo pipefail
out=${1:?Leeres Arbeitsverzeichnis angeben}
exp=docs/Experimente/LangeLaeufe
gui=Sources/GUI/EulerZiegelApp
flags=(-O -whole-module-optimization -parse-as-library -swift-version 6 -module-cache-path "$out/cache")
sed -e 's/priority: .userInitiated/priority: Probe.priority/' \
    -e '/let task = Task.detached/a\
            Probe.record("executor")
' Sources/Core/Search/RangeExecutor.swift > "$out/base"
sed '/group.addTask {$/a\
                    Probe.record("worker")
' "$out/base" > "$out/RangeExecutor.swift"
swiftc "${flags[@]}" -module-name EulerZiegelCore -emit-module -emit-library \
    $(git ls-files 'Sources/Core/*.swift' | grep -v '/RangeExecutor.swift$') \
    "$out/RangeExecutor.swift" "$exp/Probe.swift" -o "$out/libEulerZiegelCore.dylib" \
    -emit-module-path "$out/EulerZiegelCore.swiftmodule" -Xlinker -install_name -Xlinker @rpath/libEulerZiegelCore.dylib
for file in "$gui"/{Scan/ScanViewModel,Check/CheckViewModel}.swift; do
    sed -e '/let worker = Task.detached.*weak self/ {
s/priority: .userInitiated/priority: Probe.priority/
a\
                Probe.record("model")
}' -e '/try await worker.value/i\
                    Probe.record("wait")
' -e '/self.pendingRows.append(contentsOf: bricks.map/a\
                        Versuch.delivery()
' -e '/private func accept(_ batch: EulerCore.Batch) {/a\
        Versuch.delivery()
' "$file" > "$out/${file##*/}"
done
swiftc "${flags[@]}" -I "$out" -L "$out" -lEulerZiegelCore -Xlinker -rpath -Xlinker @executable_path \
    Sources/{Configuration,Storage}/*.swift "$gui"/{Store/StoreViewModel,Shared/CalibrationSession,Shared/SaveStatus,Shared/RunActivity}.swift \
    "$out"/*ViewModel.swift "$exp/Versuch.swift" -o "$out/versuch"
