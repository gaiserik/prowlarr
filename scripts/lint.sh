#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
hadolint=hadolint/hadolint@sha256:dd1bdb0186e7a2afea2a32f3fbb06b7ae401bd498e7f115fd5c820ab0e6bb519
shellcheck=koalaman/shellcheck@sha256:c9a9cafadb136460fb5a362f6d111427486be1762adb3493d80a56a53c1cc00f
golang=$(sed -n 's/.*\(golang:[^ ]*\) AS healthcheck/\1/p' Dockerfile)
run=(docker run --rm --network none -v "$PWD:/repo:ro" -w /repo)
"${run[@]}" "$hadolint" hadolint Dockerfile
"${run[@]}" "$shellcheck" shared/*.sh scripts/*.sh
"${run[@]}" -w /repo/shared/healthcheck "$golang" sh -c 'test -z "$(gofmt -l .)" && go vet . && go test .'

# The README shows the same settings as compose.yaml, without its comments.
# Le README montre les mêmes réglages que compose.yaml, sans ses commentaires.
compose() { docker compose -p lint --project-directory . -f "$1" config; }
expected=$(compose compose.yaml)
for page in README.md README.fr.md; do
  # shellcheck disable=SC2016
  shown=$(sed -n '/^```yaml$/,/^```$/{/^```/!p}' "$page" | compose -)
  diff <(echo "$expected") <(echo "$shown") || { echo "$page: differs from / diffère de compose.yaml" >&2; exit 1; }
done
echo "Lint OK"
