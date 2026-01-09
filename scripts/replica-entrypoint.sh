#!/bin/bash
set -e

export PGPASSWORD='admin'

echo ">>> REPLICA START..."

if [ ! -s "$PGDATA/PG_VERSION" ]; then
    echo ">>> REPLICA: Pusto. Klonuję z Mastera (pg-master)..."

    rm -rf "$PGDATA"/*
    chmod 700 "$PGDATA"

    pg_basebackup -h pg-master -U admin -p 5432 -D "$PGDATA" -R -X stream -v -P

    chmod 700 "$PGDATA"
    echo ">>> REPLICA: Sklonowano pomyślnie."
else
    echo ">>> REPLICA: Dane istnieją. Pomijam klonowanie."
fi

unset PGPASSWORD

exec docker-entrypoint.sh postgres
