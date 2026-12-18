#!/bin/bash
# INCIDENT 03 — Someone started a copy of the gateway by hand, then the nightly restart runs.
source "$(dirname "$0")/../scripts/common.sh"
RUNAS=${SUDO_USER:-$USER}
printf 'server.port=8080\ngateway.env=DEV\npricing.spread_bps=50\n' > /tmp/gw-dev.properties
sudo systemctl stop "$SVC"
sudo -u "$RUNAS" setsid nohup "$J21/bin/java" -Dapp.version=v1.0-manual-test \
  -Dconfig=/tmp/gw-dev.properties -cp "$APP/releases/v1.0/lib/*" com.tradegw.Gateway \
  >/tmp/gw-manual.log 2>&1 < /dev/null &
sleep 2
sudo systemctl reset-failed "$SVC" 2>/dev/null || true
sudo systemctl start "$SVC"
cat <<'MSG'

  INC-03 | P2 | trade-gateway
  ------------------------------------------------------------
  19:40  Nightly restart of trade-gateway (routine job).
  19:41  Monitoring: systemd unit trade-gateway FAILED.
         But the load-balancer health check on :8080 is GREEN.
  19:45  Traders: "prices look wider than usual".
  Find what is answering on :8080, restore the real service,
  and say what you would ask the team that caused it.
MSG
