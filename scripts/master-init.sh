#!/bin/bash
set -e

echo ">>> MASTER INIT: Konfiguracja dostępu do replikacji..."

# Zezwalamy na połączenia replikacyjne z dowolnego hosta w sieci Dockera (0.0.0.0/0)
# Używamy metody md5 (wymaga hasła)
echo "host replication admin 0.0.0.0/0 md5" >> "$PGDATA/pg_hba.conf"

# Opcjonalnie: Zezwalamy na zwykłe połączenia (np. dla Pgpoola)
echo "host all all 0.0.0.0/0 md5" >> "$PGDATA/pg_hba.conf"


echo ">>> MASTER INIT: Tworzenie slotów replikacyjnych..."
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    -- NADAJ UPRAWNIENIA REPLICATION DLA UŻYTKOWNIKA ADMIN
    ALTER USER admin WITH REPLICATION;

    -- TWORZENIE SLOTÓW REPLIKACYJNYCH
    SELECT * FROM pg_create_physical_replication_slot('replica1_slot');
    SELECT * FROM pg_create_physical_replication_slot('replica2_slot');
EOSQL

echo ">>> MASTER INIT: Konfiguracja zakończona pomyślnie."
