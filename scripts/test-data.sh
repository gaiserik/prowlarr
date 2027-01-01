#!/usr/bin/env bash
# Called by scripts/test.sh: writes a tag, then checks that it is still there.
# Appelé par scripts/test.sh : écrit une étiquette, puis vérifie qu'elle est toujours là.
#   scripts/test-data.sh CONTAINER write|check
set -euo pipefail
ctr=$1
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$ctr")
key=$(docker cp "$ctr:/config/config.xml" - | tar -xO | sed -n 's:.*<ApiKey>\(.*\)</ApiKey>.*:\1:p')
tags() { curl -fsS --noproxy "$ip" -H "X-Api-Key: $key" "$@" "http://$ip:9696/api/v1/tag"; }

case $2 in
  write) tags --json '{"label":"upgrade-test"}' >/dev/null ;;
  check) grep -q '"upgrade-test"' <<<"$(tags)" ;;
  *) exit 2 ;;
esac
