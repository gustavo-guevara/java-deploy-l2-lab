#!/bin/bash
# One-time setup: JDKs, service user, 3 releases, config, systemd unit. Deploys v1.0.
set -euo pipefail
source "$(dirname "$0")/common.sh"

echo "== 1/6 Installing Java 17 (runtime) and Java 21 (build tools)"
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq openjdk-17-jre-headless openjdk-21-jdk-headless curl >/dev/null
"$J17/bin/java" -version 2>&1 | head -1
"$J21/bin/javac" -version 2>&1

echo "== 2/6 Service user tradegw"
id tradegw >/dev/null 2>&1 || sudo useradd --system --no-create-home --shell /usr/sbin/nologin tradegw
id tradegw

echo "== 3/6 Checking port $PORT is free"
if sudo ss -ltnH "sport = :$PORT" | grep -q .; then
  sudo ss -ltnp "sport = :$PORT"
  echo "Port $PORT is in use. Stop that process (or a service from another lab) and run setup again."; exit 1
fi

echo "== 4/6 Building releases v1.0, v1.1, v1.2"
sudo mkdir -p "$APP/bin" "$APP/releases" /etc/trade-gateway
sudo rm -rf "$APP/releases/"*
sudo JAVAC="$J21/bin/javac" JAR="$J21/bin/jar" bash "$LAB/scripts/build.sh" "$APP/releases"

echo "== 5/6 Installing launcher, config and systemd unit"
sudo install -m 755 "$LAB/bin/start.sh" "$APP/bin/start.sh"
sed "s|__JAVA17__|$J17|" "$LAB/config/trade-gateway.env" | sudo tee /etc/trade-gateway/trade-gateway.env >/dev/null
sudo install -m 640 -o root -g tradegw "$LAB/config/app.properties" /etc/trade-gateway/app.properties
sudo chown root:tradegw /etc/trade-gateway /etc/trade-gateway/trade-gateway.env
sudo chmod 750 /etc/trade-gateway; sudo chmod 640 /etc/trade-gateway/trade-gateway.env
sudo install -m 644 "$LAB/systemd/trade-gateway.service" /etc/systemd/system/trade-gateway.service
sudo ln -sfn "$APP/releases/v1.0" "$APP/current"
echo v1.0 | sudo tee "$APP/.previous" >/dev/null
sudo systemctl daemon-reload
sudo systemctl enable "$SVC" >/dev/null 2>&1
sudo systemctl reset-failed "$SVC" 2>/dev/null || true
sudo systemctl restart "$SVC"

echo "== 6/6 Smoke test"
sleep 3
bash "$LAB/scripts/probe.sh"
echo; echo "Setup complete. Next: bash scripts/status.sh"
