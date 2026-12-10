#!/usr/bin/env bash
set -euo pipefail

KOK="$(cd "$(dirname "$0")/.." && pwd)"
set -a
source "$KOK/.env"
set +a

PSQL=(docker exec -i datatlas-db psql -v ON_ERROR_STOP=1 -q -U "$POSTGRES_USER" -d "$POSTGRES_DB")

KLASORLER=()
for arg in "$@"; do
    if [[ "$arg" == "--sifirla" ]]; then
        echo "atlas ve stg şemaları siliniyor..."
        echo "DROP SCHEMA IF EXISTS atlas CASCADE; DROP SCHEMA IF EXISTS stg CASCADE;" | "${PSQL[@]}"
    else
        KLASORLER+=("$arg")
    fi
done

if [[ ${#KLASORLER[@]} -eq 0 ]]; then
    DOSYALAR=$(ls "$KOK"/db/0*/*.sql | sort)
else
    DOSYALAR=$(for k in "${KLASORLER[@]}"; do ls "$KOK"/db/"$k"*/*.sql; done | sort)
fi

for f in $DOSYALAR; do
    echo "çalışıyor: ${f#$KOK/}"
    "${PSQL[@]}" < "$f"
done

echo "tamam"
