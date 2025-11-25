#!/bin/bash
set -e

# Hasło do admina (używanego do replikacji)
export PGPASSWORD='admin'

echo ">>> REPLICA START..."

# Sprawdzamy czy baza jest pusta
if [ ! -s "$PGDATA/PG_VERSION" ]; then
    echo ">>> REPLICA: Pusto. Klonuję z Mastera (pg-master)..."

    # Czyścimy katalog
    rm -rf "$PGDATA"/*
    chmod 700 "$PGDATA"

    # Klonowanie (-R tworzy plik standby.signal, -X stream pobiera logi WAL)
    # Używamy usera admin, bo tak ustawiłeś w docker-compose
    pg_basebackup -h pg-master -U admin -p 5432 -D "$PGDATA" -R -X stream -v -P

    chmod 700 "$PGDATA"
    echo ">>> REPLICA: Sklonowano pomyślnie."
else
    echo ">>> REPLICA: Dane istnieją. Pomijam klonowanie."
fi

unset PGPASSWORD

# Uruchomienie Postgresa
exec docker-entrypoint.sh postgres
