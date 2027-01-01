#!/usr/bin/env bash
# Called by scripts/test.sh with the name of the running container.
# Appelé par scripts/test.sh avec le nom du conteneur démarré.
set -euo pipefail
ctr=$1
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$ctr")
key=$(docker cp "$ctr:/config/config.xml" - | tar -xO | sed -n 's:.*<ApiKey>\(.*\)</ApiKey>.*:\1:p')
api() { curl -fsS --noproxy "$ip" -H "X-Api-Key: $key" "http://$ip:9696/api/v1/$1"; }

version=$(docker inspect -f '{{index .Config.Labels "org.opencontainers.image.version"}}' "$ctr")
status=$(api system/status)
expect() { grep -Eq "\"$1\": *$2" <<<"$status" || { echo "expected / attendu: $1=$2, got / reçu: $status" >&2; exit 1; }; }
expect version "\"$version\""
expect isDocker true
expect packageUpdateMechanism '"docker"'
expect databaseType '"sqLite"'

# The web UI is served, and the API rejects calls without a key.
# L'interface web est servie, et l'API refuse les appels sans clé.
page=$(curl -fsSL --noproxy "$ip" "http://$ip:9696/")
grep -qi '<title>Prowlarr' <<<"$page"
code=$(curl -s --noproxy "$ip" -o /dev/null -w '%{http_code}' "http://$ip:9696/api/v1/system/status")
[ "$code" = 401 ] || { echo "without key / API sans clé: $code, expected / attendu: 401" >&2; exit 1; }
