#!/bin/bash
# Last N lines of the service journal (default 30). Usage: bash scripts/logs.sh [N]
source "$(dirname "$0")/common.sh"
sudo journalctl -u "$SVC" -n "${1:-30}" --no-pager
