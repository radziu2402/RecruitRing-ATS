#!/bin/bash

# Parametry od Pgpoola
FAILED_NODE_ID=$1
FAILED_HOST=$2
NEW_MASTER_HOST=$3

echo "[FAILOVER] Padł węzeł: $FAILED_HOST. Nowy Szef: $NEW_MASTER_HOST"

# 1. Ustawiamy hasło dla psql (musi być zgodne z userem admin w docker-compose)
export PGPASSWORD=admin

# 2. Zamiast SSH, wysyłamy komendę SQL przez sieć (port 5432)
#    pg_promote() to funkcja Postgresa, która robi dokładnie to samo co pg_ctl promote
echo "[FAILOVER] Wysyłam rozkaz pg_promote() do $NEW_MASTER_HOST..."

psql -h "$NEW_MASTER_HOST" -U admin -d recruitring-db -c "SELECT pg_promote();"

EXIT_CODE=$?

if [ $EXIT_CODE -eq 0 ]; then
    echo "[FAILOVER] SUKCES: $NEW_MASTER_HOST awansował na Mastera."
    exit 0
else
    echo "[FAILOVER] BŁĄD: Nie udało się połączyć z $NEW_MASTER_HOST lub wykonać komendy (Kod: $EXIT_CODE)."
    exit 1
fi
