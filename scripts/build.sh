#!/bin/bash
# Builds the three releases into $1 (default /opt/trade-gateway/releases).
#   v1.0  good release, compiled for Java 17
#   v1.1  compiled for Java 21 by mistake        (incident 01)
#   v1.2  packaging forgot lib/pricing-lib.jar   (incident 02)
set -euo pipefail
LAB=$(cd "$(dirname "$0")/.." && pwd)
OUT=${1:-/opt/trade-gateway/releases}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

build() {  # build <version> <java release> <include pricing lib: yes|no> <notes>
  local v=$1 rel=$2 withlib=$3 notes=$4 d="$TMP/$1"
  mkdir -p "$d/libcls" "$d/appcls" "$OUT/$v/lib"
  "${JAVAC:-javac}" -nowarn --release "$rel" -d "$d/libcls" "$LAB"/src/lib/com/tradegw/pricing/*.java
  "${JAVAC:-javac}" -nowarn --release "$rel" -cp "$d/libcls" -d "$d/appcls" "$LAB"/src/app/com/tradegw/*.java
  "${JAR:-jar}" --create --file "$OUT/$v/lib/trade-gateway.jar" -C "$d/appcls" .
  [ "$withlib" = yes ] && "${JAR:-jar}" --create --file "$OUT/$v/lib/pricing-lib.jar" -C "$d/libcls" .
  printf '%s\n' "trade-gateway $v" "$notes" > "$OUT/$v/RELEASE_NOTES.txt"
  echo "built $OUT/$v (javac --release $rel, pricing-lib: $withlib)"
}

build v1.0 17 yes "Baseline production release."
build v1.1 21 yes "Performance improvements in quote handling."
build v1.2 17 no  "Fix: log format for /health."
