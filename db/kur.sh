#!/usr/bin/env bash
set -euo pipefail

KOK="$(cd "$(dirname "$0")/.." && pwd)"
set -a
source "$KOK/.env"
set +a

PSQL=(docker exec -i datatlas-db psql -v ON_ERROR_STOP=1 -q -U "$POSTGRES_USER" -d "$POSTGRES_DB")

if [[ "${1:-}" == "--sifirla" ]]; then
    echo "atlas ve stg şemaları siliniyor..."
    echo "DROP SCHEMA IF EXISTS atlas CASCADE; DROP SCHEMA IF EXISTS stg CASCADE;" | "${PSQL[@]}"
fi

for f in $(ls "$KOK"/db/0*/*.sql | sort); do
    echo "çalışıyor: ${f#$KOK/}"
    "${PSQL[@]}" < "$f"
done

echo "tamam"
