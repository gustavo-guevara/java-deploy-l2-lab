#!/bin/bash
# Deploys a release: switch the current symlink, restart, smoke test.
# Usage: bash scripts/deploy.sh v1.0
set -euo pipefail
source "$(dirname "$0")/common.sh"
V=${1:?usage: deploy.sh <version>}
[ -d "$APP/releases/$V" ] || { echo "No such release: $V (have: $(ls "$APP/releases" | tr '\n' ' '))"; exit 1; }
CUR=$(basename "$(readlink -f "$APP/current")")
echo "Deploying $V (current: $CUR)"
echo "$CUR" | sudo tee "$APP/.previous" >/dev/null
sudo ln -sfn "$APP/releases/$V" "$APP/current"
sudo systemctl reset-failed "$SVC" 2>/dev/null || true
sudo systemctl restart "$SVC"
sleep 3
bash "$(dirname "$0")/probe.sh"
