#!/bin/bash

# 1. Załaduj zmienne
. /opt/bitnami/scripts/pgpool-env.sh

# 2. Uruchom konfigurator
/opt/bitnami/scripts/pgpool/setup.sh

# 3. NAPRAWA KONFIGURACJI FAILOVER
echo ">>> [WRAPPER] Nadpisuję failover_command..."
sed -i "s|failover_command = .*|failover_command = '/opt/bitnami/scripts/pgpool/failover.sh %d %h %H'|" /opt/bitnami/pgpool/conf/pgpool.conf

# 4. NAPRAWA BŁĘDU pool_hba.conf (Kopiujemy plik w dobre miejsce)
if [ -f /opt/bitnami/pgpool/conf/pool_hba.conf ]; then
    echo ">>> [WRAPPER] Kopiuję pool_hba.conf do /etc..."
    cp /opt/bitnami/pgpool/conf/pool_hba.conf /opt/bitnami/pgpool/etc/pool_hba.conf
fi

# 5. Uruchomienie
info "** Starting Pgpool-II **"
exec /opt/bitnami/pgpool/bin/pgpool -n -D -f /opt/bitnami/pgpool/conf/pgpool.conf
