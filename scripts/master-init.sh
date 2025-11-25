#!/bin/bash
set -e

echo ">>> MASTER INIT: Aktualizacja pg_hba.conf..."

echo "host replication replicator 0.0.0.0/0 md5" >> "$PGDATA/pg_hba.conf"

echo ">>> MASTER INIT: Tworzenie usera replicator..."

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    CREATE USER replicator WITH REPLICATION ENCRYPTED PASSWORD 'replicator_pass';
    SELECT * FROM pg_create_physical_replication_slot('replica1_slot');
    SELECT * FROM pg_create_physical_replication_slot('replica2_slot');
EOSQL