#!/usr/bin/env bash
# backup.sh - Create a timestamped tar.gz backup of the website folder in
# ~/backups and keep only the 3 most recent backups.
# Usage:  ./backup.sh [SOURCE_DIR]   (default: <repo>/site)
# Exit codes: 0 success, 1 backup failed, 2 invalid input.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SOURCE_DIR="${1:-$REPO_DIR/site}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/backups}"
KEEP=3

# --- input check --------------------------------------------------------------
if [[ -z "$SOURCE_DIR" ]]; then
  echo "ERROR: source folder is empty." >&2
  exit 2
fi

if [[ ! -d "$SOURCE_DIR" ]]; then
  echo "ERROR: source folder '$SOURCE_DIR' does not exist." >&2
  exit 2
fi

# --- create the backup ----------------------------------------------------------
mkdir -p "$BACKUP_DIR"
TIMESTAMP="$(date '+%Y%m%d-%H%M%S')"
ARCHIVE="$BACKUP_DIR/site-backup-${TIMESTAMP}.tar.gz"

echo "==> Creating backup: $ARCHIVE"
if ! tar -czf "$ARCHIVE" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")"; then
  echo "ERROR: backup failed; removing partial archive." >&2
  rm -f "$ARCHIVE"
  exit 1
fi

if [[ ! -s "$ARCHIVE" ]]; then
  echo "ERROR: backup archive is empty; removing it." >&2
  rm -f "$ARCHIVE"
  exit 1
fi

# --- keep only the 3 newest backups ---------------------------------------------
shopt -s nullglob
archives=("$BACKUP_DIR"/site-backup-*.tar.gz)

if (( ${#archives[@]} > KEEP )); then
  mapfile -t sorted < <(ls -1t "${archives[@]}")
  for old in "${sorted[@]:KEEP}"; do
    if ! rm -f "$old"; then
      echo "ERROR: could not remove old backup '$old'." >&2
      exit 1
    fi
  done
fi

echo "==> Backup done. Keeping the 3 most recent backups in $BACKUP_DIR"
exit 0
