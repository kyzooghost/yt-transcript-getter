#!/usr/bin/env bash
# Export Chrome cookies for x.com to a Netscape-format cookies file via yt-dlp.
# Triggers a macOS keychain prompt for "Chrome Safe Storage" - user must click Allow.
# Usage: export_cookies.sh [output_path]  (default /tmp/x-cookies.txt)
#
# Chrome profile: set CHROME_PROFILE in the environment or in the repo-root .env
# (gitignored; see .env.example). Defaults to "Default". Profile folder names are
# listed in chrome://version ("Profile Path") - for example "Profile 2".
set -euo pipefail

OUT="${1:-/tmp/x-cookies.txt}"
ENV_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)/.env"

# Read only CHROME_PROFILE from .env; do not source the file.
if [[ -z "${CHROME_PROFILE:-}" && -f "$ENV_FILE" ]]; then
  CHROME_PROFILE="$(sed -nE 's/^[[:space:]]*CHROME_PROFILE=(.*)$/\1/p' "$ENV_FILE" | tail -n 1 | sed -E 's/^["'\'']//; s/["'\''][[:space:]]*$//')"
fi
CHROME_PROFILE="${CHROME_PROFILE:-Default}"

if ! command -v yt-dlp >/dev/null 2>&1; then
  echo "ERROR: yt-dlp not found. Install with: brew install yt-dlp" >&2
  exit 127
fi

# --skip-download avoids fetching media; we only need the cookie jar extraction.
# yt-dlp exits non-zero for the "Unsupported URL" result even when cookies are written,
# so success is judged by the cookies file, not the exit code.
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT
yt-dlp --no-update --cookies-from-browser "chrome:${CHROME_PROFILE}" --cookies "$OUT" \
  --skip-download "https://x.com" >"$LOG" 2>&1 || true

if [[ -s "$OUT" ]]; then
  chmod 600 "$OUT"
  echo "OK cookies exported to $OUT ($(wc -l < "$OUT") lines, profile: ${CHROME_PROFILE})"
else
  echo "ERROR: cookies file empty or missing at $OUT (profile: ${CHROME_PROFILE})" >&2
  rg -i 'error' "$LOG" >&2 || true
  echo "Set CHROME_PROFILE in .env to the profile folder that is logged into x.com." >&2
  exit 1
fi
