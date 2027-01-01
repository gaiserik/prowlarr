#!/usr/bin/env bash
# Fails if the image has a high or critical CVE with an available fix.
# Échoue si l'image contient une CVE haute ou critique qui a un correctif.
#   scripts/scan.sh [IMAGE]
set -euo pipefail
image=${1:-prowlarr:dev}
root=$(cd "$(dirname "$0")/.." && pwd)
trivy=aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36

# The image goes through an archive: Trivy does not need the Docker socket.
# L'image passe par une archive : Trivy n'a pas besoin du socket Docker.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
docker save "$image" -o "$work/image.tar"
chmod 644 "$work/image.tar"; chmod 755 "$work"
cp "$root/.trivyignore.yaml" "$work/ignore.yaml" 2>/dev/null || echo '{}' > "$work/ignore.yaml"

# TRIVY_DOCKER_ARGS: extra docker options (proxy, local CA...).
# TRIVY_DOCKER_ARGS : options docker supplémentaires (proxy, autorité locale...).
trivy() {
  # shellcheck disable=SC2086
  docker run --rm --cap-drop ALL --security-opt no-new-privileges:true \
    -v "$work:/work:ro" -v trivy-cache:/root/.cache/trivy ${TRIVY_DOCKER_ARGS:-} "$trivy" \
    image --input /work/image.tar --scanners vuln,secret --no-progress --skip-version-check \
    --db-repository mirror.gcr.io/aquasec/trivy-db:2 "$@"
}

# SARIF_FILE: full report for the GitHub Security tab, unfixed CVEs included.
# SARIF_FILE : rapport complet pour l'onglet Security, CVE sans correctif comprises.
if [ -n "${SARIF_FILE:-}" ]; then trivy --format sarif > "$SARIF_FILE"; fi
# REPORT_FILE: the same report as a readable table.
# REPORT_FILE : le même rapport, en tableau lisible.
if [ -n "${REPORT_FILE:-}" ]; then trivy --format table > "$REPORT_FILE"; fi
# SBOM_FILE: list of the components in the image.
# SBOM_FILE : liste des composants de l'image.
if [ -n "${SBOM_FILE:-}" ]; then trivy --format spdx-json > "$SBOM_FILE"; fi

trivy --ignorefile /work/ignore.yaml --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1
