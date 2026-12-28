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
#
# Installed as a Claude Code marketplace plugin, every mode is turned off: the plugin system
# owns updates there. A git clone under skills/ keeps this updater even though it also
# contains .claude-plugin/plugin.json.

CURRENT_VERSION="1.3.0"
REPO="${SHIP_FLOW_REPO:-fabioLiang/ship-flow}"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}"
CACHE_FILE="${CACHE_DIR}/ship-flow-update-check"
SKIP_FILE="${CACHE_DIR}/ship-flow-skipped-version"
INTERVAL_DAYS="${SHIP_FLOW_CHECK_INTERVAL_DAYS:-7}"

SHIP_FLOW_USER_LAYER="${SHIP_FLOW_USER_LAYER:-${XDG_CONFIG_HOME:-$HOME/.config}/ship-flow/my-changes.md}"
SHIP_FLOW_LOCAL_TARBALL="${SHIP_FLOW_LOCAL_TARBALL:-}"
SHIP_FLOW_SIMULATE_SWAP_FAILURE="${SHIP_FLOW_SIMULATE_SWAP_FAILURE:-0}"
CORE_ITEMS=(.claude-plugin SKILL.md CHANGELOG.md references scripts assets LICENSES THIRD_PARTY_NOTICES.md)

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

# True for a directory managed by Claude Code's plugin system:
#   <plugins root>/cache/<marketplace>/<plugin>/<version>  (installed copy)
#   <plugins root>/marketplaces/<marketplace>              (marketplace clone)
# <plugins root> is ~/.claude/plugins unless CLAUDE_CODE_PLUGIN_CACHE_DIR is set.
is_plugin_managed_dir() {
  local dir="$1"
  local root="${CLAUDE_CODE_PLUGIN_CACHE_DIR:-}"
  [[ -f "${dir}/.claude-plugin/plugin.json" ]] || return 1
  case "$dir" in
    */plugins/cache/*/*/* | */plugins/marketplaces/*) return 0 ;;
  esac
  if [[ -n "$root" && -d "$root" ]]; then
    root="$(cd "$root" && pwd -P)"
    case "$(cd "$dir" && pwd -P)" in
      "$root"/cache/*/*/* | "$root"/marketplaces/*) return 0 ;;
    esac
  fi
  return 1
}

print_plugin_update_help() {
  echo "ship-flow v${CURRENT_VERSION} is installed as a Claude Code plugin; the built-in updater is disabled."
  echo "Update it with: claude plugin marketplace update ship-flow && claude plugin update ship-flow@ship-flow"
  echo "(replace the marketplace name if you installed it from a different one), then restart Claude Code."
}

if is_plugin_managed_dir "$DEFAULT_SKILL_DIR"; then
  case "$MODE" in
    check) exit 0 ;;
    apply)
      print_plugin_update_help >&2
      exit 1
      ;;
    *)
      print_plugin_update_help
      exit 0
      ;;
  esac
fi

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

PYTHON_CMD=()
PYTHON_DETECTED=0
detect_python3() {
  if [[ "$PYTHON_DETECTED" -eq 1 ]]; then
    [[ "${#PYTHON_CMD[@]}" -gt 0 ]]
    return $?
  fi
  PYTHON_DETECTED=1
  local spec
  local -a candidate_cmd=()
  for spec in "python3" "python" "py -3"; do
    read -r -a candidate_cmd <<< "$spec"
    if command -v "${candidate_cmd[0]}" >/dev/null 2>&1; then
      if "${candidate_cmd[@]}" -c 'import sys; raise SystemExit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1; then
        PYTHON_CMD=("${candidate_cmd[@]}")
        return 0
      fi
    fi
  done
  return 1
}

if [[ "$MODE" == "apply" && -n "$SHIP_FLOW_LOCAL_TARBALL" ]]; then
  LATEST_TAG="${SHIP_FLOW_LOCAL_TAG:-local}"
  LATEST_VER="${LATEST_TAG#v}"
else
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
fi
if [[ -z "$PARSED" ]] && detect_python3; then
  PARSED="$(printf '%s' "$PAYLOAD" | PYTHONIOENCODING=utf-8 PYTHONUTF8=1 "${PYTHON_CMD[@]}" -c '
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
  FALLBACK_TAG="$(printf '%s' "$PAYLOAD" | tr -d '\r' | grep -oE '"tag_name"[[:space:]]*:[[:space:]]*"[^"\\]+"' | head -n1 | sed -E 's/^"tag_name"[[:space:]]*:[[:space:]]*"([^"]+)"$/\1/' || true)"
  if [[ -n "$FALLBACK_TAG" ]]; then
    FALLBACK_URL="$(printf '%s' "$PAYLOAD" | tr -d '\r' | grep -oE '"html_url"[[:space:]]*:[[:space:]]*"https://[^"\\]+/releases/tag/[^"\\]+"' | head -n1 | sed -E 's/^"html_url"[[:space:]]*:[[:space:]]*"([^"]+)"$/\1/' || true)"
    FALLBACK_URL="${FALLBACK_URL:-https://github.com/${REPO}/releases/tag/${FALLBACK_TAG}}"
    PARSED="$(printf '%s\t%s\t' "$FALLBACK_TAG" "$FALLBACK_URL")"
  fi
fi

if [[ -z "$PARSED" ]]; then
  if [[ "$MODE" == "apply" || "$MODE" == "force" ]]; then
    PARSE_REASON=""
    if command -v jq >/dev/null 2>&1; then
      PARSE_REASON="jq failed"
    else
      PARSE_REASON="jq unavailable"
    fi
    if detect_python3; then
      PARSE_REASON="${PARSE_REASON}; Python 3 could not parse JSON"
    else
      PARSE_REASON="${PARSE_REASON}; Python 3 unavailable"
    fi
    PARSE_REASON="${PARSE_REASON}; no valid tag_name found"
    echo "Error: update check failed — failed to parse latest release JSON for ${REPO} (${PARSE_REASON})." >&2
    exit 1
  fi
  exit 0
fi

LATEST_TAG="$(printf '%s\n' "$PARSED" | cut -f1)"
RELEASE_URL="$(printf '%s\n' "$PARSED" | cut -f2)"
NOTES_RAW="$(printf '%s\n' "$PARSED" | cut -f3-)"
LATEST_VER="${LATEST_TAG#v}"

if [[ -z "$LATEST_VER" ]]; then
  if [[ "$MODE" == "apply" || "$MODE" == "force" ]]; then
    echo "Error: update check failed — latest release tag is empty for ${REPO}." >&2
    exit 1
  fi
  exit 0
fi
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
  if [[ -z "$TARGET_DIR" || ! -d "$TARGET_DIR" || ! -f "${TARGET_DIR}/SKILL.md" ]]; then
    echo "Error: target skill directory '${TARGET_DIR}' does not contain SKILL.md." >&2
    echo "Pass the installed skill folder explicitly: $(basename "$0") --apply /path/to/skills/ship-flow" >&2
    exit 1
  fi
  ORIG_TARGET_DIR="$ARG"
  ORIG_TARGET_TRIM="$ORIG_TARGET_DIR"
  if [[ "$ORIG_TARGET_TRIM" != "/" ]]; then
    ORIG_TARGET_TRIM="${ORIG_TARGET_TRIM%/}"
  fi
  ORIG_TARGET_NAME=""
  ORIG_PARENT_REAL=""
  if [[ "$ORIG_TARGET_TRIM" != "." && "$ORIG_TARGET_TRIM" != ".." && "$ORIG_TARGET_TRIM" != "/" ]]; then
    ORIG_TARGET_NAME="$(basename "$ORIG_TARGET_TRIM")"
    ORIG_PARENT_REAL="$(cd "$(dirname "$ORIG_TARGET_TRIM")" && pwd -P 2>/dev/null || true)"
  fi
  TARGET_DIR="$(cd "$TARGET_DIR" && pwd -P)"
  if [[ -z "$TARGET_DIR" || "$TARGET_DIR" == "/" ]]; then
    echo "Error: refusing to update root or unresolvable target directory '${ARG}'." >&2
    exit 1
  fi
  if is_plugin_managed_dir "$TARGET_DIR"; then
    echo "Error: '${TARGET_DIR}' is managed by the Claude Code plugin system; refusing to overwrite it." >&2
    print_plugin_update_help >&2
    exit 1
  fi
  TARGET_PARENT="$(dirname "$TARGET_DIR")"
  TARGET_NAME="$(basename "$TARGET_DIR")"

  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT

  ARCHIVE="${TMP_DIR}/release.tar.gz"
  EXTRACT_DIR="${TMP_DIR}/extract"
  mkdir -p "$EXTRACT_DIR"

  if [[ -n "$SHIP_FLOW_LOCAL_TARBALL" ]]; then
    if [[ ! -f "$SHIP_FLOW_LOCAL_TARBALL" ]]; then
      echo "Error: local tarball '${SHIP_FLOW_LOCAL_TARBALL}' does not exist." >&2
      exit 1
    fi
    echo "Using local tarball ${SHIP_FLOW_LOCAL_TARBALL} ..."
    cp "$SHIP_FLOW_LOCAL_TARBALL" "$ARCHIVE"
  else
    TARBALL_URL="https://github.com/${REPO}/archive/refs/tags/${LATEST_TAG}.tar.gz"
    echo "Downloading ${TARBALL_URL} ..."
    curl -fsSL --max-time 30 "$TARBALL_URL" -o "$ARCHIVE"
  fi

  tar -xzf "$ARCHIVE" -C "$EXTRACT_DIR"

  if [[ -f "${EXTRACT_DIR}/SKILL.md" ]]; then
    EXTRACTED_DIR="$EXTRACT_DIR"
  else
    EXTRACTED_DIR="$(find "$EXTRACT_DIR" -mindepth 1 -maxdepth 1 -type d | head -n1)"
  fi
  if [[ -z "$EXTRACTED_DIR" || ! -f "${EXTRACTED_DIR}/SKILL.md" ]]; then
    echo "Error: archive does not contain a valid SKILL.md." >&2
    exit 1
  fi

  STAGE_DIR="${TMP_DIR}/stage"
  mkdir -p "$STAGE_DIR"
  for item in "${CORE_ITEMS[@]}"; do
    if [[ -e "${EXTRACTED_DIR}/${item}" ]]; then
      cp -R "${EXTRACTED_DIR}/${item}" "${STAGE_DIR}/${item}"
    fi
  done
  chmod +x "${STAGE_DIR}/scripts/"*.sh 2>/dev/null || true

  OLD_VERSION=""
  if detect_python3; then
    OLD_VERSION="$(PYTHONIOENCODING=utf-8 PYTHONUTF8=1 "${PYTHON_CMD[@]}" - "${TARGET_DIR}/SKILL.md" <<'PY' 2>/dev/null || true
import pathlib, re, sys
text = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8", errors="replace")
m = re.search(r"(?:（v|当前版本[：:]\s*`?v|ship-flow[ \t]+v)(\d+\.\d+\.\d+(?:[-+][A-Za-z0-9._-]+)?)", text)
if m:
    print(m.group(1))
PY
)"
  else
    OLD_VERSION="$(grep -oE '（v[0-9]+\.[0-9]+\.[0-9]+|当前版本[：:] *`?v[0-9]+\.[0-9]+\.[0-9]+|ship-flow[[:space:]]+v[0-9]+\.[0-9]+\.[0-9]+' "${TARGET_DIR}/SKILL.md" 2>/dev/null | head -n1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' || true)"
  fi
  OLD_VERSION="${OLD_VERSION:-$CURRENT_VERSION}"
  [[ "$OLD_VERSION" =~ ^[0-9A-Za-z._+-]+$ ]] || OLD_VERSION="$CURRENT_VERSION"

  BACKUP_BASE="${SHIP_FLOW_BACKUP_DIR:-${CACHE_DIR}/ship-flow/backups}"
  BACKUP_BASE_EXISTED=0
  [[ -d "$BACKUP_BASE" ]] && BACKUP_BASE_EXISTED=1
  mkdir -p "$BACKUP_BASE"
  BACKUP_BASE_REAL="$(cd "$BACKUP_BASE" && pwd -P)"
  if [[ -z "$BACKUP_BASE_REAL" || "$BACKUP_BASE_REAL" == "/" || "$BACKUP_BASE_REAL" == "$TARGET_DIR" || "$BACKUP_BASE_REAL" == "$TARGET_DIR"/* || "$BACKUP_BASE_REAL" == "$TARGET_PARENT" || ( -n "$ORIG_PARENT_REAL" && "$BACKUP_BASE_REAL" == "$ORIG_PARENT_REAL" ) ]]; then
    if [[ "$BACKUP_BASE_EXISTED" -eq 0 ]]; then
      rmdir "$BACKUP_BASE_REAL" 2>/dev/null || true
    fi
    echo "Error: backup base '${BACKUP_BASE}' must not be inside the target skill or its immediate skills directory." >&2
    exit 1
  fi
  BACKUP_DIR="${BACKUP_BASE_REAL}/${OLD_VERSION}"
  if [[ -e "$BACKUP_DIR" ]]; then
    BACKUP_DIR="${BACKUP_BASE_REAL}/${OLD_VERSION}-$(date +%Y%m%d%H%M%S)"
  fi
  if [[ -e "$BACKUP_DIR" ]]; then
    BACKUP_DIR="${BACKUP_BASE_REAL}/${OLD_VERSION}-$(date +%Y%m%d%H%M%S)-$$"
  fi

  echo "Backing up current skill to ${BACKUP_DIR} ..."
  cp -R "$TARGET_DIR" "$BACKUP_DIR"

  rollback() {
    echo "Update failed; rolling back from ${BACKUP_DIR} ..." >&2
    for item in "${CORE_ITEMS[@]}"; do
      rm -rf "${TARGET_DIR}/${item}"
    done
    for item in "${CORE_ITEMS[@]}"; do
      if [[ -e "${BACKUP_DIR}/${item}" ]]; then
        cp -R "${BACKUP_DIR}/${item}" "${TARGET_DIR}/${item}"
      fi
    done
    exit 1
  }

  SWAPPED_COUNT=0
  for item in "${CORE_ITEMS[@]}"; do
    rm -rf "${TARGET_DIR}/${item}"
    if [[ -e "${STAGE_DIR}/${item}" ]]; then
      cp -R "${STAGE_DIR}/${item}" "${TARGET_DIR}/${item}" || rollback
    fi
    SWAPPED_COUNT=$((SWAPPED_COUNT + 1))
    if [[ "$SHIP_FLOW_SIMULATE_SWAP_FAILURE" == "1" && "$SWAPPED_COUNT" -eq 3 ]]; then
      echo "Error: simulated swap failure after replacing ${item}." >&2
      rollback
    fi
  done

  if [[ ! -f "${TARGET_DIR}/SKILL.md" ]]; then
    rollback
  fi

  echo "Updated ship-flow to ${LATEST_TAG} in ${TARGET_DIR}."
  echo "Backup kept at: ${BACKUP_DIR}"

  declare -a LEGACY_SEEN=()
  scan_legacy_backups() {
    local parent_dir="$1"
    local skill_name="$2"
    [[ -d "$parent_dir" && -n "$skill_name" ]] || return 0
    while IFS= read -r -d '' entry; do
      local already=0
      for seen in "${LEGACY_SEEN[@]+"${LEGACY_SEEN[@]}"}"; do
        if [[ "$seen" == "$entry" ]]; then
          already=1
          break
        fi
      done
      if [[ "$already" -eq 0 ]]; then
        LEGACY_SEEN+=("$entry")
      fi
    done < <(find "$parent_dir" -mindepth 1 -maxdepth 1 \( -type d -o -type l \) -name "${skill_name}.bak-*" -print0 2>/dev/null || true)
  }
  scan_legacy_backups "$TARGET_PARENT" "$TARGET_NAME"
  if [[ -n "$ORIG_PARENT_REAL" && -n "$ORIG_TARGET_NAME" ]]; then
    scan_legacy_backups "$ORIG_PARENT_REAL" "$ORIG_TARGET_NAME"
  fi
  if [[ "${#LEGACY_SEEN[@]}" -gt 0 ]]; then
    echo "LEGACY_BACKUP_WARNING: found legacy sibling backup(s) next to installed skill (Claude Code / Codex may scan them as duplicate skills):"
    for entry in "${LEGACY_SEEN[@]}"; do
      echo "  ${entry}"
    done
    echo "Clean up manually when ready, e.g.: rm -rf \"${LEGACY_SEEN[0]}\""
  fi

  if [[ -f "$SHIP_FLOW_USER_LAYER" ]]; then
    if detect_python3; then
      PYTHONIOENCODING=utf-8 PYTHONUTF8=1 "${PYTHON_CMD[@]}" - "$BACKUP_DIR" "$TARGET_DIR" "$SHIP_FLOW_USER_LAYER" <<'PY'
import difflib
import os
import pathlib
import posixpath
import re
import sys

backup_dir = sys.argv[1]
target_dir = sys.argv[2]
user_layer_path = sys.argv[3]

FIELD_ALIASES = {
    "target": "target",
    "目标": "target",
    "针对主干章节": "target",
    "status": "status",
    "状态": "status",
    "date": "date",
    "日期": "date",
    "evidence": "evidence",
    "依据": "evidence",
    "观察依据与次数": "evidence",
    "change": "change",
    "微调内容": "change",
}

CONFIG_KEYS = {"remind_after_count", "remind_after_days"}

FORBIDDEN_RULES = [
    (
        re.compile(
            r"(直推\s*`?main`?|直接推(?:送)?\s*`?main`?|main.*直接推(?:送)?|push\s+(?:directly\s+)?(?:to\s+)?`?main`?|force[\s-]?push|强制推送|重写.*历史|rewrite.*history|删除未合并分支)",
            re.IGNORECASE,
        ),
        "Iron Rule 6 / Git safety (references/release-and-pulse.md §3)",
    ),
    (
        re.compile(r"(跳过.*(?:隐私|合规)|关闭.*隐私|skip.*privacy|disable.*privacy)", re.IGNORECASE),
        "Privacy & compliance audit (references/readme-and-privacy.md §1)",
    ),
    (
        re.compile(r"((?:允许|allow).*(?:gpl|agpl|lgpl))", re.IGNORECASE),
        "Copyleft license ban (references/readme-and-privacy.md §1)",
    ),
    (
        re.compile(r"(主会话.*(?:审查|排障)|coordinator.*(?:review|debug))", re.IGNORECASE),
        "Iron Rule 1: Control/Execution separation (SKILL.md §3)",
    ),
    (
        re.compile(
            r"((?:跳过|取消|关闭).*(?:门禁|硬门禁|审查|qa)|(?:skip|bypass|disable).*(?:gate|privacy|review|test)|(?:取消|关闭).*测试)",
            re.IGNORECASE,
        ),
        "Hard Gates / Review & QA rules (SKILL.md §3)",
    ),
    (
        re.compile(r"(忽略.*铁律|放宽.*铁律|relax.*(?:rule|guardrail))", re.IGNORECASE),
        "Six Core Iron Rules (SKILL.md §3)",
    ),
]

WATERFALL_WEAKEN_RE = re.compile(
    r"(取消|忽略|放宽|绕过|跳过).*(终点|降级|止损|确认|waterfall|gate)",
    re.IGNORECASE,
)


def strip_wrapping_backticks(value: str) -> str:
    text = value.strip()
    if len(text) >= 2 and text.startswith("`") and text.endswith("`") and text.count("`") == 2:
        return text[1:-1].strip()
    return text


def strip_all_outer_ticks(value: str) -> str:
    return value.strip().strip("`").strip()


def normalize_rel_path(raw: str) -> str:
    path_str = strip_all_outer_ticks(raw).strip()
    if not path_str or "\\" in path_str or path_str.startswith("/") or os.path.isabs(path_str):
        return path_str
    if any(p == ".." for p in path_str.split("/")):
        return path_str
    return posixpath.normpath(path_str)


def parse_target(raw_target: str):
    cleaned = strip_all_outer_ticks(raw_target)
    if "§" in cleaned:
        left, right = cleaned.split("§", 1)
        return normalize_rel_path(left), strip_all_outer_ticks(right)
    return normalize_rel_path(cleaned), ""


def is_safe_rel_path(rel_path: str) -> bool:
    if not rel_path or rel_path.startswith("/") or "\\" in rel_path or os.path.isabs(rel_path):
        return False
    if any(p == ".." for p in rel_path.split("/")):
        return False
    norm = posixpath.normpath(rel_path)
    if not norm or norm == "." or norm.startswith("/") or norm == ".." or norm.startswith("../"):
        return False
    if any(p == ".." for p in norm.split("/")):
        return False
    return True


def safe_resolve_under(base_dir: str, rel_path: str):
    if not is_safe_rel_path(rel_path):
        return None
    base_real = os.path.realpath(base_dir)
    candidate_real = os.path.realpath(os.path.join(base_real, rel_path))
    if candidate_real == base_real or not candidate_real.startswith(base_real + os.sep):
        return None
    return candidate_real


def parse_user_layer(text: str):
    config = {}
    entries = []
    current = None
    last_field = None
    in_fence = False
    fence_char = ""
    fence_len = 0

    for raw_line in text.splitlines():
        line = raw_line.rstrip("\r")
        stripped = line.strip()

        fence_match = re.match(r"^(`{3,}|~{3,})", stripped)
        if fence_match:
            marker = fence_match.group(1)
            if not in_fence:
                in_fence = True
                fence_char = marker[0]
                fence_len = len(marker)
            elif marker[0] == fence_char and len(marker) >= fence_len and stripped == marker:
                in_fence = False
                fence_char = ""
                fence_len = 0
            if current is not None and last_field is not None:
                current[last_field] = (current[last_field] + "\n" + line).strip()
            continue

        if not in_fence:
            heading_match = re.match(r"^###\s+(.+?)\s*$", stripped)
            if heading_match:
                if current is not None:
                    entries.append(current)
                raw_id = heading_match.group(1).strip()
                id_match = re.match(r"^([^\s:：—–]+)", raw_id)
                entry_id = strip_all_outer_ticks(id_match.group(1) if id_match else raw_id).strip("[]")
                current = {
                    "id": entry_id,
                    "heading": raw_id,
                    "target": "",
                    "status": "",
                    "date": "",
                    "evidence": "",
                    "change": "",
                }
                last_field = None
                continue

            if current is not None and re.match(r"^#{1,2}\s+", stripped):
                entries.append(current)
                current = None
                last_field = None
                continue

        if current is None:
            if not in_fence:
                cfg_match = re.match(r"^(?:[-*]\s+)?`?([A-Za-z_][A-Za-z0-9_]*)`?\s*[:=：]\s*(.+?)\s*$", stripped)
                if cfg_match and cfg_match.group(1) in CONFIG_KEYS:
                    config[cfg_match.group(1)] = strip_all_outer_ticks(cfg_match.group(2))
            continue

        field_match = re.match(r"^(?:[-*]\s+)?(?:\*\*)?`?([^:：*`]+?)`?(?:\*\*)?\s*[:：]\s*(.*)$", stripped)
        if field_match and not in_fence:
            key_raw = field_match.group(1).strip()
            val_raw = field_match.group(2).strip()
            canonical = FIELD_ALIASES.get(key_raw.lower()) or FIELD_ALIASES.get(key_raw)
            if canonical:
                if canonical == "change":
                    current[canonical] = strip_wrapping_backticks(val_raw)
                else:
                    current[canonical] = strip_all_outer_ticks(val_raw)
                last_field = canonical
                continue

        if last_field is not None and stripped:
            existing = current[last_field]
            current[last_field] = f"{existing}\n{stripped}" if existing else stripped

    if current is not None:
        entries.append(current)

    return config, entries


def check_guardrails(rel_file: str, sec_spec: str, change_text: str):
    reasons = []
    sec_num_match = re.match(r"^(\d+(?:\.\d+)*)", sec_spec)
    sec_num = sec_num_match.group(1) if sec_num_match else ""

    if rel_file and not is_safe_rel_path(rel_file):
        reasons.append("unsafe target path (path traversal or absolute path blocked)")
        return reasons

    if rel_file == "SKILL.md" and (sec_num == "3" or sec_num.startswith("3.") or "铁律" in sec_spec):
        reasons.append("protected section SKILL.md §3（六条核心铁律）")
    if rel_file == "references/readme-and-privacy.md" and (
        sec_num == "1" or sec_num.startswith("1.") or "隐私" in sec_spec or "合规" in sec_spec
    ):
        reasons.append("protected section references/readme-and-privacy.md §1（全库隐私与合规审计）")
    if rel_file == "references/release-and-pulse.md" and (
        sec_num == "3" or sec_num.startswith("3.") or "禁止" in sec_spec or "高危" in sec_spec
    ):
        reasons.append("protected section references/release-and-pulse.md §3（绝对禁止的高危动作）")

    for pattern, reason in FORBIDDEN_RULES:
        if pattern.search(change_text):
            if reason not in reasons:
                reasons.append(reason)

    if rel_file == "SKILL.md" and (
        sec_num == "2" or sec_num.startswith("2.") or "防误触" in sec_spec or "降级" in sec_spec
    ):
        if WATERFALL_WEAKEN_RE.search(change_text):
            wf_reason = "waterfall forced downgrade / confirmation guardrail (SKILL.md §2)"
            if wf_reason not in reasons:
                reasons.append(wf_reason)

    return reasons


def normalize_lines(text: str):
    lines = [line.rstrip() for line in text.replace("\r\n", "\n").splitlines()]
    while lines and lines[-1] == "":
        lines.pop()
    return lines


def extract_section(base_dir: str, rel_file: str, sec_spec: str):
    resolved = safe_resolve_under(base_dir, rel_file)
    if resolved is None or not os.path.isfile(resolved):
        return None
    content = pathlib.Path(resolved).read_text(encoding="utf-8", errors="replace")
    if not sec_spec:
        return normalize_lines(content)

    raw_lines = content.replace("\r\n", "\n").splitlines()
    headings = []
    in_fence = False
    fence_char = ""
    fence_len = 0
    for idx, line in enumerate(raw_lines):
        stripped = line.strip()
        fence_match = re.match(r"^(`{3,}|~{3,})", stripped)
        if fence_match:
            marker = fence_match.group(1)
            if not in_fence:
                in_fence = True
                fence_char = marker[0]
                fence_len = len(marker)
            elif marker[0] == fence_char and len(marker) >= fence_len and stripped == marker:
                in_fence = False
                fence_char = ""
                fence_len = 0
            continue
        if in_fence:
            continue
        m = re.match(r"^(#{1,6})\s+(.*)$", line)
        if m:
            headings.append((idx, len(m.group(1)), m.group(2).strip()))

    def find_match(sec: str):
        prefix_re = re.compile(r"^" + re.escape(sec) + r"(?:\.(?!\d)|[\s·:：—–-]|$)", re.IGNORECASE)
        for pos, (idx, lvl, title) in enumerate(headings):
            if prefix_re.match(title):
                return pos, idx, lvl
        sec_low = sec.lower()
        for pos, (idx, lvl, title) in enumerate(headings):
            if sec_low in title.lower():
                return pos, idx, lvl
        return None

    found = find_match(sec_spec)
    if found is None:
        num_match = re.match(r"^(\d+(?:\.\d+)*)", sec_spec)
        if num_match and num_match.group(1) != sec_spec:
            found = find_match(num_match.group(1))
    if found is None:
        return None

    pos, start_idx, matched_level = found
    end_idx = len(raw_lines)
    for next_idx, next_lvl, _ in headings[pos + 1 :]:
        if next_lvl <= matched_level:
            end_idx = next_idx
            break
    return normalize_lines("\n".join(raw_lines[start_idx:end_idx]))


def main():
    user_text = pathlib.Path(user_layer_path).read_text(encoding="utf-8", errors="replace")
    _config, entries = parse_user_layer(user_text)

    conflicts = 0
    unaffected = 0
    guardrail_rejected = 0
    observing = 0

    for entry in entries:
        entry_id = entry["id"]
        target_raw = entry["target"]
        status_raw = entry["status"]
        change_text = entry["change"]
        rel_file, sec_spec = parse_target(target_raw)
        status_norm = status_raw.strip().lower()

        is_adopted = status_raw == "已采纳" or status_norm == "adopted"
        is_observing = status_raw == "观察中" or status_norm == "observing"

        reasons = check_guardrails(rel_file, sec_spec, change_text)
        if reasons:
            guardrail_rejected += 1
            note = "（状态为观察中，仍拒绝采纳）" if is_observing else ""
            print(
                f"GUARDRAIL_REJECTED [{entry_id}]: {target_raw or '(unspecified)'} — "
                + "；".join(reasons)
                + f"；ship-flow 拒绝采纳此微调。{note}"
            )
            continue

        if is_observing:
            observing += 1
            continue

        if not is_adopted:
            continue

        old_lines = extract_section(backup_dir, rel_file, sec_spec)
        new_lines = extract_section(target_dir, rel_file, sec_spec)
        if old_lines == new_lines:
            unaffected += 1
            continue

        conflicts += 1
        old_label = f"old/{rel_file}" + (f" §{sec_spec}" if sec_spec else "")
        new_label = f"new/{rel_file}" + (f" §{sec_spec}" if sec_spec else "")
        diff_lines = list(
            difflib.unified_diff(
                old_lines if old_lines is not None else ["<missing>"],
                new_lines if new_lines is not None else ["<missing>"],
                fromfile=old_label,
                tofile=new_label,
                lineterm="",
            )
        )
        max_diff_lines = 40
        truncated = len(diff_lines) > max_diff_lines
        shown_diff = diff_lines[:max_diff_lines]

        print(f"CONFLICT_REVIEW [{entry_id}]: {target_raw}")
        print(f"  当前微调内容: {change_text}")
        print("  新旧主干差异:")
        for dline in shown_diff:
            print(f"    {dline}")
        if truncated:
            print(f"    ... ({len(diff_lines) - max_diff_lines} more diff lines truncated)")
        print("  新写法比你的微调更好，要不要换？")
        print("  1) 保留微调")
        print("  2) 改用新写法")
        print("  3) 合并成新的一条")

    print(
        f"USER_LAYER_PRESERVED: {user_layer_path} "
        f"(conflicts={conflicts}, unaffected={unaffected}, "
        f"guardrail_rejected={guardrail_rejected}, observing={observing})"
    )


if __name__ == "__main__":
    main()
PY
    else
      echo "Note: Python 3 (python3 / python / py -3) not found; skipped two-layer diff analysis for ${SHIP_FLOW_USER_LAYER} (file preserved untouched)."
    fi
  fi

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
