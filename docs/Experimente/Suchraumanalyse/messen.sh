#!/bin/bash
# Misst die Laufzeit je Suchweg mit einem Worker, einem Paket und ohne Add-ons.
# Aufruf: messen.sh <Pfad zur Release-CLI>
# Die Datenbank bleibt unberührt (EULERZIEGEL_STORE wird entfernt, kein --store).
set -euo pipefail
cli=${1:?Pfad zur Release-CLI eulerziegel}
runs=(
  "--algo brute-force --mode direct --ranges 1-20000"
  "--algo brute-force --mode direct --ranges 1-40000"
  "--algo brute-force --mode side-pairs --ranges 1-30000"
  "--algo brute-force --mode side-pairs --ranges 1-60000"
  "--algo euclid --mode side-pairs --ranges 1-1000000"
  "--algo euclid --mode side-pairs --ranges 1-10000000"
  "--algo euclid --mode direct --ranges 1-10000000"
  "--algo gaussian --mode direct --ranges 1-1000000"
  "--algo gaussian --mode direct --ranges 1-3000000"
  "--algo gaussian --mode direct --ranges 1-10000000"
  "--algo gaussian --mode direct --ranges 1-30000000"
  "--algo gaussian --mode side-pairs --ranges 1-1000000"
  "--algo gaussian --mode side-pairs --ranges 1-10000000"
)
for args in "${runs[@]}"; do
  # shellcheck disable=SC2086
  out=$(env -u EULERZIEGEL_STORE "$cli" $args --workers 1 --range-size 100000000 --add-ons off 2>&1)
  echo "$args | $(grep -E '^Dauer' <<<"$out" | cut -d'|' -f1)"
done
