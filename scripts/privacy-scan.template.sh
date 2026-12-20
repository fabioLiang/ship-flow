#!/usr/bin/env bash
set -euo pipefail

# Template: copy to scripts/privacy-scan.sh to audit tracked files
# before public commits/releases. Exit code 1 if suspicious matches remain.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

FOUND=0

echo "=== Privacy, Secret & Metadata Scan (${ROOT_DIR##*/}) ==="

# 1. Tracked .env* files (allow only *.example / *.template)
ENV_FILES="$(git ls-files '*.env*' '.env*' 2>/dev/null | grep -vE '\.(example|template)$' || true)"
if [[ -n "$ENV_FILES" ]]; then
  echo ""
  echo "[WARN] Tracked .env files detected:"
  printf '%s\n' "$ENV_FILES"
  FOUND=1
else
  echo "[OK] Tracked .env files: 0"
fi

# Exclude lockfiles, build outputs, and binary assets from text grep.
EXCLUDES=(
  ':!pnpm-lock.yaml'
  ':!package-lock.json'
  ':!yarn.lock'
  ':!**/Cargo.lock'
  ':!**/dist/**'
  ':!**/target/**'
  ':!**/node_modules/**'
  ':!*.png'
  ':!*.jpg'
  ':!*.jpeg'
  ':!*.webp'
  ':!*.ico'
  ':!*.icns'
  ':!*.woff2'
  ':!*.woff'
  ':!*.ttf'
)

scan_pattern() {
  local label="$1"
  local pattern="$2"
  local matches
  if matches="$(git grep -nIE -- "$pattern" -- . "${EXCLUDES[@]}" 2>/dev/null || true)"; then
    if [[ -n "$matches" ]]; then
      echo ""
      echo "[WARN] ${label}:"
      printf '%s\n' "$matches"
      FOUND=1
    else
      echo "[OK] ${label}: 0 matches"
    fi
  fi
}

scan_pattern "Absolute local paths" '(/home/[A-Za-z0-9._-]+|/Users/[A-Za-z0-9._-]+|C:\\Users\\|%USERPROFILE%|devbox://|\.gemini/jetski)'
scan_pattern "Hardcoded secrets / tokens" '(ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{20,}|-----BEGIN [A-Z ]+PRIVATE KEY-----)'
scan_pattern "Possible email addresses (inspect for false positives like @2x filenames)" '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'

# 2. Optional EXIF / GPS check on showcase & sample images
MEDIA_FILES="$(git ls-files 'docs/assets/*' 'public/samples/*' '**/public/samples/*' 2>/dev/null | grep -iE '\.(jpg|jpeg|webp|png)$' || true)"
if [[ -n "$MEDIA_FILES" ]]; then
  if command -v python3 >/dev/null 2>&1 && python3 -c "import PIL" >/dev/null 2>&1; then
    echo ""
    echo "=== Media EXIF/GPS Metadata Check (PIL) ==="
    if ! printf '%s\n' "$MEDIA_FILES" | python3 -c '
import sys
from PIL import Image

flagged = 0
for line in sys.stdin:
    path = line.strip()
    if not path:
        continue
    try:
        with Image.open(path) as im:
            exif = im.getexif()
            if exif and len(exif) > 0:
                print(f"[WARN] EXIF tags present ({len(exif)}): {path}")
                flagged = 1
            else:
                print(f"[OK] Clean metadata: {path}")
    except Exception as exc:
        print(f"[INFO] Skipped unreadable image {path}: {exc}")
sys.exit(flagged)
'; then
      FOUND=1
    fi
  elif command -v exiftool >/dev/null 2>&1; then
    echo ""
    echo "=== Media EXIF/GPS Metadata Check (exiftool) ==="
    while IFS= read -r img; do
      [[ -z "$img" ]] && continue
      gps="$(exiftool -s -s -s -GPSPosition -Artist -OwnerName -SerialNumber "$img" 2>/dev/null || true)"
      if [[ -n "$gps" ]]; then
        echo "[WARN] Sensitive metadata in ${img}: ${gps}"
        FOUND=1
      else
        echo "[OK] Clean sensitive metadata: ${img}"
      fi
    done <<< "$MEDIA_FILES"
  else
    echo "[INFO] Media EXIF check skipped (install Pillow or exiftool to enable)."
  fi
fi

echo ""
echo "=== Git Commit Author Emails ==="
if git rev-parse --verify HEAD >/dev/null 2>&1; then
  git log --format='%an <%ae>' | sort -u
else
  echo "(no commits yet)"
fi

echo ""
if [[ "$FOUND" -ne 0 ]]; then
  echo "REVIEW REQUIRED: Inspect flagged matches above before publishing."
  exit 1
else
  echo "PASS: Automated privacy scan found 0 high-risk matches."
fi
