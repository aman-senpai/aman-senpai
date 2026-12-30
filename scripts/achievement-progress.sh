#!/usr/bin/env bash
# Run with an authenticated GitHub CLI: bash scripts/achievement-progress.sh [login]
# Public counts are estimates. GitHub may also count private contributions.
set -euo pipefail

login=${1:-aman-senpai}
if [[ ! $login =~ ^[A-Za-z0-9-]+$ ]]; then
  echo "Expected a GitHub username" >&2
  exit 2
fi

progress() {
  local label=$1 count=$2 target
  shift 2
  for target in "$@"; do
    if (( count < target )); then
      printf '%s: %d / %d (%d to go)\n' "$label" "$count" "$target" "$((target - count))"
      return
    fi
  done
  printf '%s: %d (highest milestone reached)\n' "$label" "$count"
}

# Thresholds: https://github.com/Schweinepriester/github-profile-achievements
merged=$(gh api -X GET search/issues -f q="author:$login is:pr is:merged is:public" \
  -F per_page=1 --jq 'if .incomplete_results then error("Incomplete search") else .total_count end')
top=$(gh api graphql -f login="$login" -f query='
  query($login: String!) {
    user(login: $login) {
      repositories(first: 1, ownerAffiliations: OWNER, privacy: PUBLIC,
                   isFork: false, orderBy: {field: STARGAZERS, direction: DESC}) {
        nodes { name stargazerCount }
      }
    }
  }' --jq '.data.user.repositories.nodes[] | [.name, .stargazerCount] | @tsv')

printf 'Public progress for @%s\n' "$login"
progress "Pull Shark (merged PRs)" "$merged" 2 16 128 1024
if [[ -n $top ]]; then
  IFS=$'\t' read -r repo stars <<< "$top"
  progress "Starstruck ($repo stars)" "$stars" 16 128 512 4096
else
  echo "Starstruck: no public non-fork repositories"
fi
