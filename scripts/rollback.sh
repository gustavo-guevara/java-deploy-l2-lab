#!/bin/bash
# Rolls back to the release recorded in /opt/trade-gateway/.previous.
set -euo pipefail
source "$(dirname "$0")/common.sh"
PREV=$(cat "$APP/.previous")
echo "Rolling back to $PREV"
bash "$(dirname "$0")/deploy.sh" "$PREV"
