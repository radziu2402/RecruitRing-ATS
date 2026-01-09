#!/bin/bash

. /opt/bitnami/scripts/pgpool-env.sh

/opt/bitnami/scripts/pgpool/setup.sh

echo ">>> [WRAPPER] Nadpisuję failover_command..."
sed -i "s|failover_command = .*|failover_command = '/opt/bitnami/scripts/pgpool/failover.sh %d %h %H'|" /opt/bitnami/pgpool/conf/pgpool.conf

if [ -f /opt/bitnami/pgpool/conf/pool_hba.conf ]; then
    echo ">>> [WRAPPER] Kopiuję pool_hba.conf do /etc..."
    cp /opt/bitnami/pgpool/conf/pool_hba.conf /opt/bitnami/pgpool/etc/pool_hba.conf
fi

info "** Starting Pgpool-II **"
exec /opt/bitnami/pgpool/bin/pgpool -n -D -f /opt/bitnami/pgpool/conf/pgpool.conf
