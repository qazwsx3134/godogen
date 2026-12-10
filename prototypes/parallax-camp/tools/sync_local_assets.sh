#!/usr/bin/env bash
# Sync gitignored local reference assets (art/wz283_local, art/placeholder_har)
# between two computers via a shared cloud folder (iCloud Drive / Google Drive / Syncthing).
#
# Usage:
#   # Push from Machine A to your cloud folder:
#   bash tools/sync_local_assets.sh push "$HOME/Library/Mobile Documents/com~apple~CloudDocs/parallax-camp-assets"
#   # Pull on Machine B from the same cloud folder:
#   bash tools/sync_local_assets.sh pull "$HOME/Library/Mobile Documents/com~apple~CloudDocs/parallax-camp-assets"
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJ_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
MODE="${1:-}"
CLOUD_DIR="${2:-}"

if [[ "$MODE" != "push" && "$MODE" != "pull" ]] || [[ -z "$CLOUD_DIR" ]]; then
  echo "Usage: $0 <push|pull> <cloud_folder_path>"
  exit 1
fi

DIRS=("art/wz283_local" "art/placeholder_har")
mkdir -p "$CLOUD_DIR"

for rel in "${DIRS[@]}"; do
  local_path="$PROJ_DIR/$rel"
  remote_path="$CLOUD_DIR/$rel"
  if [[ "$MODE" == "push" ]]; then
    if [[ -d "$local_path" ]]; then
      mkdir -p "$remote_path"
      rsync -av --delete "$local_path/" "$remote_path/"
      echo "[PUSH] $rel -> $remote_path"
    fi
  else
    if [[ -d "$remote_path" ]]; then
      mkdir -p "$local_path"
      rsync -av --delete "$remote_path/" "$local_path/"
      echo "[PULL] $remote_path -> $rel"
    fi
  fi
done
echo "Done ($MODE)."
