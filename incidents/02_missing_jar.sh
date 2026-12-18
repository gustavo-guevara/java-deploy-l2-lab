#!/bin/bash
# INCIDENT 02 — The release pipeline deploys v1.2.
source "$(dirname "$0")/../scripts/common.sh"
bash "$LAB/scripts/deploy.sh" v1.2 >/dev/null 2>&1
cat <<'MSG'

  INC-02 | P1 | trade-gateway
  ------------------------------------------------------------
  19:20  CHG-4830: release v1.2 ("fix: log format for /health")
         deployed. Post-deploy health check: GREEN.
  19:22  Traders: every quote request fails with "internal error".
  Monitoring still shows the service UP.
  Find the cause, restore service, and explain why the health
  check did not catch it.
MSG
