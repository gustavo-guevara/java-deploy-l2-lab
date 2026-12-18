#!/bin/bash
# One-screen view: systemd state, deployed release, runtime, port owner, endpoints.
source "$(dirname "$0")/common.sh"
echo "== systemd"
systemctl show "$SVC" -p ActiveState -p SubState -p Result -p MainPID -p NRestarts --no-pager | sed 's/^/  /'
echo "== release"
echo "  current  -> $(basename "$(readlink -f "$APP/current")")"
echo "  previous    $(cat "$APP/.previous" 2>/dev/null)"
echo "  available   $(ls "$APP/releases" | tr '\n' ' ')"
echo "== runtime (from /etc/trade-gateway/trade-gateway.env)"
JH=$(sudo sed -n 's/^JAVA_HOME=//p' /etc/trade-gateway/trade-gateway.env)
echo "  JAVA_HOME=$JH  ($("$JH/bin/java" -version 2>&1 | head -1))"
echo "== who listens on :$PORT"
sudo ss -ltnpH "sport = :$PORT" | sed 's/^/  /'
sudo ss -ltnH "sport = :$PORT" | grep -q . || echo "  (nobody)"
echo "== endpoints"
bash "$(dirname "$0")/probe.sh" | sed 's/^/  /'
