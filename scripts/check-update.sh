#!/usr/bin/env bash
set -euo pipefail

# Non-intrusive GitHub Release update checker & safe pull updater for ship-flow.
# Modes:
#   (default)                  Check at most once every 7 days; quiet on skip/offline.
#   --force                    Bypass 7-day cache & skipped version and check now.
#   --skip <version>           Remember a version to suppress prompts until a newer release.
#   --apply [target_skill_dir] Pull latest release tarball, verify SKILL.md, backup old dir,
#                              and swap safely (auto-rollback on failure).
#
# Disable completely with SHIP_FLOW_NO_UPDATE_CHECK=1.

CURRENT_VERSION="1.0.0"
REPO="${SHIP_FLOW_REPO:-fabioLiang/ship-flow}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}"
CACHE_FILE="${CACHE_DIR}/ship-flow-update-check"
SKIP_FILE="${CACHE_DIR}/ship-flow-skipped-version"
INTERVAL_DAYS="${SHIP_FLOW_CHECK_INTERVAL_DAYS:-7}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_SKILL_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

MODE="check"
ARG=""
case "${1:-}" in
  "") MODE="check" ;;
  --force) MODE="force" ;;
  --skip)
    MODE="skip"
    ARG="${2:-}"
    ;;
  --apply)
    MODE="apply"
    ARG="${2:-$DEFAULT_SKILL_DIR}"
    ;;
  *)
    echo "Usage: $(basename "$0") [--force | --skip <version> | --apply [target_skill_dir]]" >&2
    exit 2
    ;;
esac

if [[ "$MODE" == "skip" ]]; then
  if [[ -z "$ARG" ]]; then
    echo "Error: --skip requires a version string (e.g. --skip 1.1.0)" >&2
    exit 2
  fi
  mkdir -p "$CACHE_DIR"
  STRIPPED="${ARG#v}"
  printf '%s\n' "$STRIPPED" > "$SKIP_FILE"
  echo "Skipped ship-flow updates for version v${STRIPPED}."
  exit 0
fi

if [[ "$MODE" == "check" && "${SHIP_FLOW_NO_UPDATE_CHECK:-0}" == "1" ]]; then
  exit 0
fi

if [[ "$REPO" == *"<owner>"* || -z "$REPO" ]]; then
  if [[ "$MODE" != "check" ]]; then
    echo "ship-flow v${CURRENT_VERSION}: update repo not configured (set SHIP_FLOW_REPO=<owner>/<repo>)."
  fi
  exit 0
fi

NOW="$(date +%s)"
INTERVAL_SECS="$((INTERVAL_DAYS * 86400))"

if [[ "$MODE" == "check" && -f "$CACHE_FILE" ]]; then
  LAST_CHECK="$(cat "$CACHE_FILE" 2>/dev/null || echo 0)"
  if [[ "$LAST_CHECK" =~ ^[0-9]+$ ]] && (( NOW - LAST_CHECK < INTERVAL_SECS )); then
    exit 0
  fi
fi

mkdir -p "$CACHE_DIR"

fetch_latest_release() {
  local out=""
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    out="$(gh api "repos/${REPO}/releases/latest" 2>/dev/null || true)"
  fi
  if [[ -z "$out" ]] && command -v curl >/dev/null 2>&1; then
    out="$(curl -fsSL --max-time 8 "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null || true)"
  fi
  printf '%s' "$out"
}

PAYLOAD="$(fetch_latest_release)"

# Record check attempt timestamp even if offline so we do not spam retries.
printf '%s\n' "$NOW" > "$CACHE_FILE"

if [[ -z "$PAYLOAD" ]]; then
  if [[ "$MODE" == "apply" ]]; then
    echo "Error: unable to reach GitHub Releases for ${REPO}." >&2
    exit 1
  elif [[ "$MODE" == "force" ]]; then
    echo "ship-flow v${CURRENT_VERSION}: unable to reach GitHub Releases for ${REPO}."
  fi
  exit 0
fi

PARSED=""
if command -v jq >/dev/null 2>&1; then
  PARSED="$(printf '%s' "$PAYLOAD" | jq -r '[.tag_name // "", .html_url // "", (.body // "" | split("\n") | map(select(length > 0)) | .[0:6] | join("\n"))] | @tsv' 2>/dev/null || true)"
elif command -v python3 >/dev/null 2>&1; then
  PARSED="$(printf '%s' "$PAYLOAD" | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
    tag = str(d.get("tag_name") or "")
    url = str(d.get("html_url") or "")
    lines = [l for l in str(d.get("body") or "").splitlines() if l.strip()][:6]
    print(f"{tag}\t{url}\t" + "\\n".join(lines))
except Exception:
    pass
' 2>/dev/null || true)"
fi

if [[ -z "$PARSED" ]]; then
  [[ "$MODE" == "apply" ]] && { echo "Error: failed to parse latest release JSON." >&2; exit 1; }
  exit 0
fi

LATEST_TAG="$(printf '%s' "$PARSED" | cut -f1)"
RELEASE_URL="$(printf '%s' "$PARSED" | cut -f2)"
NOTES_RAW="$(printf '%s' "$PARSED" | cut -f3-)"
LATEST_VER="${LATEST_TAG#v}"

if [[ -z "$LATEST_VER" ]]; then
  [[ "$MODE" == "apply" ]] && { echo "Error: latest release tag is empty." >&2; exit 1; }
  exit 0
fi

is_newer() {
  local cur="$1"
  local lat="$2"
  [[ "$cur" == "$lat" ]] && return 1
  local highest
  highest="$(printf '%s\n%s\n' "$cur" "$lat" | sort -V | tail -n1)"
  [[ "$highest" == "$lat" ]]
}

if [[ "$MODE" == "apply" ]]; then
  TARGET_DIR="$ARG"
  if [[ -z "$TARGET_DIR" || ! -f "${TARGET_DIR}/SKILL.md" ]]; then
    echo "Error: target skill directory '${TARGET_DIR}' does not contain SKILL.md." >&2
    echo "Pass the installed skill folder explicitly: $(basename "$0") --apply /path/to/skills/ship-flow" >&2
    exit 1
  fi

  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT

  TARBALL_URL="https://github.com/${REPO}/archive/refs/tags/${LATEST_TAG}.tar.gz"
  ARCHIVE="${TMP_DIR}/release.tar.gz"

  echo "Downloading ${TARBALL_URL} ..."
  curl -fsSL --max-time 30 "$TARBALL_URL" -o "$ARCHIVE"
  tar -xzf "$ARCHIVE" -C "$TMP_DIR"

  EXTRACTED_DIR="$(find "$TMP_DIR" -mindepth 1 -maxdepth 1 -type d | head -n1)"
  if [[ -z "$EXTRACTED_DIR" || ! -f "${EXTRACTED_DIR}/SKILL.md" ]]; then
    echo "Error: downloaded archive does not contain a valid SKILL.md." >&2
    exit 1
  fi

  STAGE_DIR="${TMP_DIR}/stage"
  mkdir -p "$STAGE_DIR"
  for item in SKILL.md CHANGELOG.md references scripts assets; do
    if [[ -e "${EXTRACTED_DIR}/${item}" ]]; then
      cp -R "${EXTRACTED_DIR}/${item}" "${STAGE_DIR}/${item}"
    fi
  done
  chmod +x "${STAGE_DIR}/scripts/"*.sh 2>/dev/null || true

  BACKUP_DIR="${TARGET_DIR}.bak-${CURRENT_VERSION}"
  if [[ -e "$BACKUP_DIR" ]]; then
    BACKUP_DIR="${TARGET_DIR}.bak-${CURRENT_VERSION}-$(date +%Y%m%d%H%M%S)"
  fi

  echo "Backing up current skill to ${BACKUP_DIR} ..."
  cp -R "$TARGET_DIR" "$BACKUP_DIR"

  rollback() {
    echo "Update failed; rolling back from ${BACKUP_DIR} ..." >&2
    rm -rf "${TARGET_DIR}/SKILL.md" "${TARGET_DIR}/CHANGELOG.md" "${TARGET_DIR}/references" "${TARGET_DIR}/scripts" "${TARGET_DIR}/assets"
    for item in SKILL.md CHANGELOG.md references scripts assets; do
      if [[ -e "${BACKUP_DIR}/${item}" ]]; then
        cp -R "${BACKUP_DIR}/${item}" "${TARGET_DIR}/${item}"
      fi
    done
    exit 1
  }

  for item in SKILL.md CHANGELOG.md references scripts assets; do
    rm -rf "${TARGET_DIR}/${item}"
    if [[ -e "${STAGE_DIR}/${item}" ]]; then
      cp -R "${STAGE_DIR}/${item}" "${TARGET_DIR}/${item}" || rollback
    fi
  done

  if [[ ! -f "${TARGET_DIR}/SKILL.md" ]]; then
    rollback
  fi

  echo "Updated ship-flow to ${LATEST_TAG} in ${TARGET_DIR}."
  echo "Backup kept at: ${BACKUP_DIR}"
  exit 0
fi

if [[ "$MODE" == "check" && -f "$SKIP_FILE" ]]; then
  SKIPPED_VER="$(cat "$SKIP_FILE" 2>/dev/null || true)"
  if [[ -n "$SKIPPED_VER" && "$SKIPPED_VER" == "$LATEST_VER" ]]; then
    exit 0
  fi
fi

if is_newer "$CURRENT_VERSION" "$LATEST_VER"; then
  echo "UPDATE_AVAILABLE: ship-flow ${LATEST_TAG} (current: v${CURRENT_VERSION})"
  echo "URL: ${RELEASE_URL}"
  if [[ -n "$NOTES_RAW" ]]; then
    echo "Highlights:"
    printf '%b\n' "$NOTES_RAW"
  fi
  echo "Ask user first: [Update] -> run --apply | [Skip] -> run --skip ${LATEST_VER} | [Later] -> do nothing."
elif [[ "$MODE" == "force" ]]; then
  echo "ship-flow v${CURRENT_VERSION} is up to date (latest: ${LATEST_TAG})."
fi
