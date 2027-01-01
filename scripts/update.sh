#!/usr/bin/env bash
# Updates VERSION and COMMIT in the Dockerfile.
# Met à jour VERSION et COMMIT dans le Dockerfile.
#   scripts/update.sh [VERSION]
# Without VERSION, uses the latest stable release on GitHub.
# Sans VERSION, prend la dernière version stable publiée sur GitHub.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=Prowlarr/Prowlarr
version=${1:-}

if [ -z "$version" ]; then
  auth=()
  [ -z "${GH_TOKEN:-}" ] || auth=(-H "Authorization: Bearer $GH_TOKEN")
  version=$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$repo/releases/latest" | jq -er .tag_name)
  version=${version#v}
fi
[[ $version =~ ^[0-9]+(\.[0-9]+){3}$ ]] || { echo "unexpected version / version inattendue: $version" >&2; exit 1; }

current=$(sed -n 's/^ARG VERSION=//p' Dockerfile)
if [ "$version" = "$current" ]; then echo "already up to date / déjà à jour: $version"; exit 0; fi

# For an annotated tag, the ^{} line holds the commit; it comes last.
# Pour un tag annoté, la ligne ^{} donne le commit ; elle arrive en dernier.
commit=$(git ls-remote "https://github.com/$repo" "refs/tags/v$version" "refs/tags/v$version^{}" | tail -1 | cut -f1)
[[ $commit =~ ^[0-9a-f]{40}$ ]] || { echo "tag not found / tag introuvable: v$version" >&2; exit 1; }

sed -i -e "s/^ARG VERSION=.*/ARG VERSION=$version/" -e "s/^ARG COMMIT=.*/ARG COMMIT=$commit/" Dockerfile
sed -i "s/$current/$version/g" README.md README.fr.md docs/installation.md docs/installation.fr.md
echo "$current -> $version ($commit)"
