#!/bin/bash
# INCIDENT 04 — Config management pushes app.properties with the wrong owner/mode.
source "$(dirname "$0")/../scripts/common.sh"
sudo chown root:root /etc/trade-gateway/app.properties
sudo chmod 600 /etc/trade-gateway/app.properties
sudo systemctl reset-failed "$SVC" 2>/dev/null || true
sudo systemctl restart "$SVC"
cat <<'MSG'

  INC-04 | P1 | trade-gateway
  ------------------------------------------------------------
  20:00  Config management pushed app.properties (no content
         change, "standardised file ownership").
  20:01  Monitoring: trade-gateway DOWN.
  20:02  An engineer tried "systemctl restart" twice. It now
         says "Start request repeated too quickly".
  No new release was deployed. Find the cause and restore service.
MSG
