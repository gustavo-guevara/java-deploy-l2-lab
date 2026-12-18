#!/bin/bash
# INCIDENT 01 — The release pipeline deploys v1.1.
source "$(dirname "$0")/../scripts/common.sh"
bash "$LAB/scripts/deploy.sh" v1.1 >/dev/null 2>&1
cat <<'MSG'

  INC-01 | P2 | trade-gateway
  ------------------------------------------------------------
  19:00  CHG-4821: release v1.1 ("performance improvements")
         deployed by the release pipeline.
  19:01  Monitoring: trade-gateway DOWN. Quote screen shows
         "service unavailable".
  The developer says "it works on my laptop".
  Find the cause, restore service, and say what the dev team
  must change before v1.1 can go out again.
MSG
