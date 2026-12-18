#!/bin/bash
# Calls the two endpoints the way a monitor / a trader's screen would.
source "$(dirname "$0")/common.sh"
for path in /health "/price?sym=GS"; do
  printf '%-16s ' "GET $path"
  curl -s -m 3 -w '  -> HTTP %{http_code}\n' "http://localhost:$PORT$path" || echo "  (connection failed)"
done
