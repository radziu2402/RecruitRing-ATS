#!/bin/bash
set -e

export PGPASSWORD='replicator_pass'

echo ">>> REPLICA START..."

# Sprawdzamy czy baza jest pusta (brak pliku PG_VERSION)
if [ ! -s "$PGDATA/PG_VERSION" ]; then
    echo ">>> REPLICA: Pusto. Klonuję z Mastera..."

    # Czyścimy katalog, żeby pg_basebackup nie marudził
    rm -rf "$PGDATA"/*
    chmod 700 "$PGDATA"

    # Komenda klonowania:
    # -h pg-master: adres mastera
    # -U replicator: użytkownik stworzony w poprzednim skrypcie
    # -R: tworzy plik standby.signal (tryb repliki)
    # -X stream: pobiera logi WAL
    pg_basebackup -h pg-master -U replicator -p 5432 -D "$PGDATA" -R -X stream -v -P

    chmod 700 "$PGDATA"
    echo ">>> REPLICA: Sklonowano."
else
    echo ">>> REPLICA: Dane są. Pomijam klonowanie."
fi

unset PGPASSWORD

# Uruchamiamy oryginalny start Postgresa
exec docker-entrypoint.sh postgres