#!/usr/bin/env bash
set -euo pipefail

# Template: copy to scripts/gh-pulse.sh and replace REPO and COMPETITORS.
# Strictly read-only: NEVER creates, edits, pushes, or merges anything.

if ! command -v gh >/dev/null 2>&1; then
  echo "Error: gh CLI is not installed or not in PATH" >&2
  exit 1
fi

gh auth status >/dev/null 2>&1 || {
  echo "Error: gh not authenticated" >&2
  exit 1
}

REPO="${PULSE_REPO:-<owner>/<repo>}"
TIMESTAMP="$(date -u +"%Y-%m-%d %H:%M UTC")"

COMPETITORS=(
  # "owner/competitor-a"
  # "owner/competitor-b"
)

echo "# GitHub Pulse — ${REPO}"
echo ""
echo "_Generated at ${TIMESTAMP}_"
echo ""
echo "## 1. Repository Health"
echo ""
echo "### Open Issues"
if issues_out="$(gh issue list -R "$REPO" --state open --limit 10 \
  --json number,title,updatedAt,labels \
  --jq 'if length == 0 then "None" else .[] | "- #\(.number) \(.title)" + (if (.labels | length) > 0 then " [\(.labels | map(.name) | join(", "))]" else "" end) + " _(updated " + (if .updatedAt then .updatedAt[0:10] else "-" end) + ")_" end' 2>/dev/null)"; then
  printf '%s\n' "${issues_out:-None}"
else
  echo "_Unavailable (failed to query open issues)_"
fi

echo ""
echo "### Open Pull Requests"
if prs_out="$(gh pr list -R "$REPO" --state open --limit 10 \
  --json number,title,isDraft,updatedAt \
  --jq 'if length == 0 then "None" else .[] | "- #\(.number) " + (if .isDraft then "[Draft] " else "" end) + "\(.title) _(updated " + (if .updatedAt then .updatedAt[0:10] else "-" end) + ")_" end' 2>/dev/null)"; then
  printf '%s\n' "${prs_out:-None}"
else
  echo "_Unavailable (failed to query open PRs)_"
fi

echo ""
echo "### Recent GitHub Actions Runs (Latest 5)"
if runs_out="$(gh run list -R "$REPO" --limit 5 \
  --json databaseId,workflowName,headBranch,status,conclusion,createdAt \
  --jq 'if length == 0 then "None" else .[] | "- `#\(.databaseId)` **\(.workflowName)** (`\(.headBranch)`) — \(.status)" + (if (.conclusion // "") != "" then " / \(.conclusion)" else "" end) + " _(" + (if .createdAt then .createdAt[0:10] else "-" end) + ")_" end' 2>/dev/null)"; then
  printf '%s\n' "${runs_out:-None}"
else
  echo "_Unavailable (failed to query Actions runs)_"
fi

if [[ "${#COMPETITORS[@]}" -gt 0 ]]; then
  echo ""
  echo "## 2. Competitor Pulse"
  echo ""
  echo "| Repo | Stars | Language | Last Pushed | Latest Release |"
  echo "| :--- | ---: | :--- | :--- | :--- |"
  for comp in "${COMPETITORS[@]}"; do
    if row="$(gh repo view "$comp" \
      --json stargazerCount,primaryLanguage,pushedAt,latestRelease \
      --jq '"\(.stargazerCount // 0) | \(.primaryLanguage.name // "-") | " + (if .pushedAt then .pushedAt[0:10] else "-" end) + " | \(.latestRelease.tagName // "None")"' 2>/dev/null)"; then
      echo "| [\`${comp}\`](https://github.com/${comp}) | ${row} |"
    else
      echo "| [\`${comp}\`](https://github.com/${comp}) | N/A | N/A | N/A | Unavailable |"
    fi
  done
fi
