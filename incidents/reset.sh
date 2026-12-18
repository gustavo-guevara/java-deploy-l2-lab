#!/bin/bash
# Puts everything back to the healthy baseline: v1.0, correct config, no manual copies.
source "$(dirname "$0")/../scripts/common.sh"
pkill -f 'app.version=v1.0-manual-test' 2>/dev/null || sudo pkill -f 'app.version=v1.0-manual-test' 2>/dev/null || true
rm -f /tmp/gw-dev.properties /tmp/gw-manual.log
sudo chown root:tradegw /etc/trade-gateway/app.properties
sudo chmod 640 /etc/trade-gateway/app.properties
sleep 1
bash "$LAB/scripts/deploy.sh" v1.0
echo v1.0 | sudo tee "$APP/.previous" >/dev/null
echo "Reset complete: v1.0 running."
