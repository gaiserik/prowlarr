#!/usr/bin/env bash
# Checks an image under the locked-down production settings.
# Vérifie une image dans les conditions de production verrouillées.
#   scripts/test.sh [IMAGE]
# PREVIOUS=IMAGE also tests the update from that image, with its data.
# PREVIOUS=IMAGE teste aussi la mise à jour depuis cette image, avec ses données.
set -euo pipefail

image=${1:-prowlarr:dev}
ctr="test-prowlarr-$$"
vol="$ctr-data"
list=$(mktemp)
failures=0

cleanup() {
  docker rm -fv "$ctr" "$ctr-fs" >/dev/null 2>&1 || true
  docker volume rm "$vol" >/dev/null 2>&1 || true
  rm -f "$list"
}
trap cleanup EXIT

ok() { echo "  ok    $1"; }
ko() { echo "  FAIL / ÉCHEC $1"; failures=$((failures + 1)); }
verify() { local label=$1; shift; if "$@"; then ok "$label"; else ko "$label"; fi; }

wait_healthy() {
  local state
  for _ in $(seq 90); do
    state=$(docker inspect -f '{{.State.Status}}/{{.State.Health.Status}}' "$ctr")
    case $state in
      running/healthy) return 0 ;;
      exited/*) break ;;
    esac
    sleep 1
  done
  echo "state / état: $state" >&2
  docker logs --tail 40 "$ctr" >&2
  return 1
}

echo "== $image: content / contenu"
docker create --name "$ctr-fs" "$image" >/dev/null
docker export "$ctr-fs" | tar -tvf - > "$list"
no_match() { ! grep -Eq "$1" "$list"; }
verify "no shell, no package manager / ni shell ni gestionnaire de paquets" no_match ' (usr/)?s?bin/(sh|ash|bash|busybox|apk)( |$)'
verify "no setuid or setgid binary / aucun binaire setuid ou setgid" no_match '^-(..[sS]|.....[sS])'
verify "no world-writable file / aucun fichier modifiable par tous" no_match '^-.......w'
verify "apk database present / base apk présente" grep -q ' lib/apk/db/installed$' "$list"
user=$(docker inspect -f '{{.Config.User}}' "$image")
verify "non-root user / utilisateur non-root ($user)" grep -Eq '^[1-9][0-9]*(:[1-9][0-9]*)?$' <<<"$user"

echo "== $image: locked-down run / exécution verrouillée"
data=$(docker inspect -f '{{range $k, $v := .Config.Volumes}}{{println $k}}{{end}}' "$image" | head -1)
mount=()
[ -z "$data" ] || mount=(-v "$vol:$data")
start() {
  docker run -d --name "$ctr" --read-only --tmpfs /tmp:size=64m,mode=1777,noexec,nosuid,nodev \
    --cap-drop ALL --security-opt no-new-privileges:true --memory 512m --pids-limit 200 \
    "${mount[@]}" "$1" >/dev/null
}
start "$image"
verify "starts and becomes healthy / démarre et devient healthy" wait_healthy

verify "version, API and UI / version, API et interface" "$(dirname "$0")/test-app.sh" "$ctr"

verify "restarts with its data / redémarre avec ses données" bash -c "docker restart -t 20 $ctr >/dev/null"
verify "healthy after restart / healthy après redémarrage" wait_healthy
docker stop -t 20 "$ctr" >/dev/null
code=$(docker inspect -f '{{.State.ExitCode}}' "$ctr")
# 137: the app ignored SIGTERM and Docker killed it at the deadline.
# 137 : l'application a ignoré SIGTERM et Docker l'a tuée à l'échéance.
verify "stops on SIGTERM / s'arrête sur SIGTERM (code $code)" test "$code" -ne 137

# Behind a subfolder, /ping is redirected: the probe must follow.
# Derrière un sous-dossier, /ping est redirigé : la sonde doit suivre.
docker rm -fv "$ctr" >/dev/null
docker run -d --name "$ctr" --read-only --tmpfs /tmp --cap-drop ALL \
  -e PROWLARR__SERVER__URLBASE=/prowlarr "$image" >/dev/null
verify "healthy with a URL base / healthy avec une URL de base" wait_healthy

if [ -n "${PREVIOUS:-}" ]; then
  echo "== $PREVIOUS -> $image: update / mise à jour"
  here=$(dirname "$0")
  docker rm -fv "$ctr" >/dev/null
  docker volume rm "$vol" >/dev/null
  start "$PREVIOUS"
  # A broken published image must not block the one that fixes it.
  # Une image publiée cassée ne doit pas bloquer celle qui la corrige.
  if wait_healthy && "$here/test-data.sh" "$ctr" write; then
    docker stop -t 20 "$ctr" >/dev/null
    docker rm "$ctr" >/dev/null
    start "$image"
    verify "healthy with the existing data / healthy avec les données existantes" wait_healthy
    verify "version, API and UI / version, API et interface" "$here/test-app.sh" "$ctr"
    verify "data kept / données conservées" "$here/test-data.sh" "$ctr" check
  else
    echo "::warning::$PREVIOUS does not start, update not tested / ne démarre pas, mise à jour non testée"
  fi
fi

[ "$failures" -eq 0 ] || { echo "failures / échecs: $failures"; exit 1; }
echo "All good / Tout est bon"
