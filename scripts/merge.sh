#!/usr/bin/env bash
# Merges the update PRs opened by bots once all their checks have passed, then publishes.
# Fusionne les PR de mise à jour ouvertes par les bots quand tous leurs contrôles sont passés, puis publie.
#   DRY_RUN=1 scripts/merge.sh
set -euo pipefail
repo=${GITHUB_REPOSITORY:-gaiserik/prowlarr}
merged=0

# Only bots, and only branches of this repository: a fork never qualifies.
# Seulement les bots, et seulement les branches de ce dépôt : un fork est toujours exclu.
prs=$(gh api "repos/$repo/pulls?state=open&base=main&per_page=100" | jq -r --arg repo "$repo" '
  sort_by(.number)[]
  | select(.user.login == "dependabot[bot]" or .user.login == "github-actions[bot]")
  | select(.head.repo.full_name == $repo and (.draft | not))
  | [.number, .head.sha, .head.ref, .title] | @tsv')

while IFS=$'\t' read -r number sha branch title; do
  [ -n "$number" ] || continue

  # Workflow changes need a human: GitHub also refuses them from this token.
  # Un changement de workflow demande une relecture : GitHub le refuse aussi à ce jeton.
  files=$(gh api "repos/$repo/pulls/$number/files?per_page=100" | jq -r '.[] | .filename, (.previous_filename // empty)')
  if grep -q '^\.github/' <<<"$files"; then echo "#$number: manual / manuel (.github)"; continue; fi

  # lint and image must have passed, and nothing may be failed or still running.
  # lint et image doivent être passés, sans aucun contrôle en échec ou en cours.
  if ! gh api "repos/$repo/commits/$sha/check-runs?per_page=100" | jq -e '
      .check_runs
      | ([.[] | select(.conclusion == "success") | .name] | contains(["lint", "image"]))
        and all(.[]; .conclusion | IN("success", "neutral", "skipped"))' >/dev/null; then
    echo "#$number: checks not passed / contrôles non passés"; continue
  fi

  if [ -n "${DRY_RUN:-}" ]; then echo "#$number: would merge / serait fusionnée"; continue; fi
  # "sha" refuses the merge if the branch has changed since the checks.
  # « sha » refuse la fusion si la branche a changé depuis les contrôles.
  if gh api -X PUT "repos/$repo/pulls/$number/merge" -f merge_method=squash -f sha="$sha" \
      -f commit_title="$title (#$number)" -f commit_message="" --silent; then
    echo "#$number: merged / fusionnée"; merged=1
    gh api -X DELETE "repos/$repo/git/refs/heads/$branch" --silent || true
  else
    echo "::warning::#$number: merge refused / fusion refusée"
  fi
done <<<"$prs"

# A merge made with GITHUB_TOKEN does not trigger CI by itself.
# Une fusion faite avec GITHUB_TOKEN ne déclenche pas la CI toute seule.
if [ "$merged" = 1 ]; then gh api "repos/$repo/actions/workflows/build.yml/dispatches" -f ref=main --silent; fi
