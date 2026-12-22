#!/usr/bin/env bash
# healthcheck.sh - Check that the portfolio website is up and serving
# /health.txt with HTTP 200.
# Usage:  ./healthcheck.sh [URL]   (default: http://localhost/health.txt)
# Writes one dated line per run to ~/logs/healthcheck.log.
# Exit codes: 0 healthy (HTTP 200), 1 unhealthy/request failed, 2 invalid input.

set -euo pipefail

URL="${1:-http://localhost/health.txt}"
LOG_FILE="${HEALTHCHECK_LOG:-$HOME/logs/healthcheck.log}"

# --- input check --------------------------------------------------------------
if [[ -z "$URL" ]]; then
  echo "ERROR: URL is empty." >&2
  exit 2
fi

if [[ ! "$URL" =~ ^https?:// ]]; then
  echo "ERROR: URL must start with http:// or https:// (got '$URL')." >&2
  exit 2
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "ERROR: curl is not installed on this machine." >&2
  exit 2
fi

# --- perform the check ---------------------------------------------------------
mkdir -p "$(dirname "$LOG_FILE")"
now="$(date '+%Y-%m-%d %H:%M:%S')"

status="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$URL" 2>/dev/null || true)"
status="${status:-000}"

if [[ "$status" == "200" ]]; then
  echo "${now} OK HTTP ${status} ${URL}" >> "$LOG_FILE"
  echo "Health check OK: HTTP ${status} ${URL}"
  exit 0
fi

echo "${now} FAIL HTTP ${status} ${URL}" >> "$LOG_FILE"
echo "ERROR: health check failed: HTTP ${status} for ${URL}" >&2
exit 1
