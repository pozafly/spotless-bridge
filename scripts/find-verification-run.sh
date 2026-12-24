#!/usr/bin/env bash
set -euo pipefail

# An empty output makes release.yml run the full suite on the checked-out commit.
sha=$(git rev-parse HEAD)
api="repos/$GITHUB_REPOSITORY/actions"
deadline=$((SECONDS + 3600))

has_release_artifacts() {
  gh api "$api/runs/$1/artifacts?per_page=100" | jq -e --arg sha "$sha" '
    [.artifacts[]
      | select(.workflow_run.head_sha == $sha and .expired == false and .size_in_bytes > 0)
      | select((.name | startswith("native-")) or .name == "spotless-bridge-intellij-zip")
      | .name] | sort == [
        "native-linux-arm64", "native-linux-x64", "native-macos-arm64", "native-macos-x64",
        "native-windows-arm64", "native-windows-x64", "spotless-bridge-intellij-zip"
      ]' >/dev/null
}

while true; do
  if ! runs=$(gh api "$api/workflows/verify.yml/runs?branch=main&head_sha=$sha&per_page=100" |
    jq -r --arg repo "$GITHUB_REPOSITORY" --arg sha "$sha" '
      .workflow_runs[]
      | select(.path == ".github/workflows/verify.yml" and .head_branch == "main"
          and .repository.full_name == $repo and .head_repository.full_name == $repo
          and .head_sha == $sha and (.event == "push" or .event == "workflow_dispatch"))
      | [.id, .status, .conclusion] | @tsv'); then
    echo "::warning::Could not look up main verification runs."
    break
  fi

  pending=false
  while IFS=$'\t' read -r id status conclusion; do
    [[ "$id" =~ ^[0-9]+$ ]] || continue
    if [[ "$status" != completed ]]; then
      pending=true
    elif [[ "$conclusion" == success ]] && has_release_artifacts "$id"; then
      echo "run_id=$id" >> "$GITHUB_OUTPUT"
      echo "Reusing [main verification $id]($GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$id) for $sha." |
        tee -a "$GITHUB_STEP_SUMMARY"
      exit 0
    fi
  done <<< "$runs"

  if [[ "$pending" != true ]] || (( SECONDS >= deadline )); then break; fi
  echo "Waiting for main verification of $sha."
  sleep 60
done

echo "No complete main verification with all release artifacts for $sha. Running full verification." |
  tee -a "$GITHUB_STEP_SUMMARY"
