#!/bin/zsh -i
set -e
set -o pipefail
cd "${0:A:h}"
[[ -f dev.sqlite ]] || { print -u2 'dev.sqlite fehlt'; exit 1; }
if [[ -n ${EZ_BIN:-} ]]; then
    function imac_cli { "$EZ_BIN" "$@" }
else
    whence ez >/dev/null || { print -u2 'Alias ez fehlt. EZ_BIN auf den vollständigen CLI-Pfad setzen.'; exit 1; }
    function imac_cli { ez "$@" }
fi
log="Messung-$(date +%Y%m%d-%H%M%S).log"
for profil in Profile/*.json; do
    nummer=${profil:t}
    if (( $# )) && [[ " $* " != *" ${nummer[1,2]} "* ]]; then continue; fi
    optionen=()
    if [[ $profil == *-tune.json ]]; then optionen=(--tune); fi
    print ">>> $profil" | tee -a "$log"
    imac_cli --profile "$PWD/$profil" --store "$PWD/dev.sqlite" --check 1 --recheck "${optionen[@]}" 2>&1 | tee -a "$log"
done
