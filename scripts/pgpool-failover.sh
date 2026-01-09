#!/bin/bash

# Parametry przekazane przez pgpool
FAILED_NODE_ID=$1    # ID węzła, który padł
FAILED_HOST=$2       # Hostname węzła, który padł
NEW_MASTER_HOST=$3   # Hostname nowego mastera

echo "=========================================="
echo "[FAILOVER] START"
echo "[FAILOVER] Padł węzeł ID: $FAILED_NODE_ID"
echo "[FAILOVER] Padł host: $FAILED_HOST"
echo "[FAILOVER] Nowy master: $NEW_MASTER_HOST"
echo "=========================================="

export PGPASSWORD=admin

# ==========================================
# KROK 1: Awansuj nowego mastera
# ==========================================
echo "[FAILOVER] KROK 1: Awansuję $NEW_MASTER_HOST na mastera..."

psql -h "$NEW_MASTER_HOST" -U admin -d recruitring-db -c "SELECT pg_promote();"
EXIT_CODE=$?

if [ $EXIT_CODE -ne 0 ]; then
    echo "[FAILOVER] ❌ BŁĄD: Nie udało się awansować $NEW_MASTER_HOST (Kod: $EXIT_CODE)"
    exit 1
fi

echo "[FAILOVER] ✓ SUKCES: $NEW_MASTER_HOST jest teraz masterem!"

# ==========================================
# KROK 2: Wymuszenie nowej linii czasu
# ==========================================
# To jest ważne, żeby repliki wiedziały, że historia się zmieniła
echo "[FAILOVER] KROK 2: Wymuszam pg_switch_wal na nowym masterze..."
psql -h "$NEW_MASTER_HOST" -U admin -d recruitring-db -c "SELECT pg_switch_wal();"

# ==========================================
# KROK 3: Przepięcie (RE-INIT) pozostałych replik
# ==========================================
echo "[FAILOVER] KROK 3: Przepinam pozostałe repliki do nowego mastera..."

REPLICAS=("pg-master" "pg-replica1" "pg-replica2")

for REPLICA in "${REPLICAS[@]}"; do

    # Pomiń nowy master i ten co padł
    if [ "$REPLICA" == "$NEW_MASTER_HOST" ] || [ "$REPLICA" == "$FAILED_HOST" ]; then
        continue
    fi

    echo "[FAILOVER]   → Naprawiam sierotę: $REPLICA..."

    # METODA ATOMOWA: Usunięcie danych i restart.
    # Wymaga zamontowanego /var/run/docker.sock w kontenerze pgpoola.

    echo "[FAILOVER]      - Wykonuję TWARDY RESET DANYCH na $REPLICA..."
    # Używamy sh -c, żeby wildcard * zadziałał wewnątrz kontenera repliki
    docker exec -u 0 "$REPLICA" sh -c "rm -rf /var/lib/postgresql/data/*"

    echo "[FAILOVER]      - Restartuję kontener $REPLICA..."
    docker restart "$REPLICA"

    if [ $? -eq 0 ]; then
        echo "[FAILOVER]      ✓ SUKCES: $REPLICA zrestartowana (pusta). Rozpocznie ponowne klonowanie."
    else
        echo "[FAILOVER]      ❌ BŁĄD: Nie udało się zrestartować $REPLICA."
    fi

done

echo "=========================================="
echo "[FAILOVER] ✓ FAILOVER ZAKOŃCZONY POMYŚLNIE!"
echo "=========================================="
exit 0