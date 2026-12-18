#!/bin/bash
# Launcher used by systemd. Runs whatever release /opt/trade-gateway/current points to.
set -euo pipefail
APP_HOME=/opt/trade-gateway/current
VERSION=$(basename "$(readlink -f "$APP_HOME")")
exec "$JAVA_HOME/bin/java" $JAVA_OPTS \
  -Dapp.version="$VERSION" \
  -Dconfig=/etc/trade-gateway/app.properties \
  -cp "$APP_HOME/lib/*" \
  com.tradegw.Gateway
