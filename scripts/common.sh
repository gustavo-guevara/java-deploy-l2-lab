# Shared settings, sourced by the other scripts.
ARCH=$(dpkg --print-architecture)
J17=/usr/lib/jvm/java-17-openjdk-$ARCH
J21=/usr/lib/jvm/java-21-openjdk-$ARCH
APP=/opt/trade-gateway
SVC=trade-gateway
PORT=8080
LAB=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
