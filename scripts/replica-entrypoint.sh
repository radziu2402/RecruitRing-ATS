#!/bin/bash
set -e

export PGPASSWORD='admin'

echo ">>> REPLICA START..."

# Sprawdź, czy katalog danych jest pusty (lub zawiera tylko puste podkatalogi)
if [ -z "$(ls -A "$PGDATA")" ] || [ ! -s "$PGDATA/PG_VERSION" ]; then
    echo ">>> REPLICA: Katalog pusty/uszkodzony. Szukam żywego źródła danych..."

    # Lista potencjalnych dawców (kolejność nie ma znaczenia, weźmie pierwszego żywego)
    CANDIDATES=("pg-master" "pg-replica1" "pg-replica2")
    SOURCE_HOST=""
    MY_HOSTNAME=$(hostname)

    # Pętla szukająca żywego węzła
    for NODE in "${CANDIDATES[@]}"; do
        # Nie próbuj klonować od samego siebie
        if [[ "$NODE" == "$MY_HOSTNAME"* ]]; then
            continue
        fi

        echo ">>> Sprawdzam dostępność węzła: $NODE..."

        # pg_isready sprawdza czy baza odpowiada (timeout 2s)
        if pg_isready -h "$NODE" -U admin -d recruitring-db -t 2 >/dev/null 2>&1; then
            echo ">>> SUKCES: Węzeł $NODE żyje! Wybieram go jako źródło."
            SOURCE_HOST="$NODE"
            break
        else
            echo ">>> Węzeł $NODE nie odpowiada."
        fi
    done

    # Jeśli nie znaleziono nikogo
    if [ -z "$SOURCE_HOST" ]; then
        echo ">>> BŁĄD KRYTYCZNY: Nie znaleziono żadnego aktywnego węzła! Nie mam skąd pobrać danych."
        exit 1
    fi

    # Czyszczenie i przygotowanie
    rm -rf "$PGDATA"/*
    chmod 700 "$PGDATA"

    echo ">>> REPLICA: Rozpoczynam klonowanie z $SOURCE_HOST..."

    # -R (write-recovery-conf) jest kluczowe - samo wpisze poprawne primary_conninfo!
    pg_basebackup -h "$SOURCE_HOST" -U admin -p 5432 -D "$PGDATA" -R -X stream -v -P

    chmod 700 "$PGDATA"
    echo ">>> REPLICA: Sklonowano pomyślnie z $SOURCE_HOST."
else
    echo ">>> REPLICA: Dane istnieją. Pomijam klonowanie."
fi

unset PGPASSWORD

exec docker-entrypoint.sh postgres