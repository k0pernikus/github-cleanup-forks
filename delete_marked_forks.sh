#!/bin/bash

INPUT_FILE="mark_for_deletion.txt"
PROTECTED_FILE="protected_forks.txt"
DELETED_FILE="deleted_forks.txt"

cleanup_and_exit() {
  exit 1
}
trap cleanup_and_exit SIGINT

resolve_gh() {
  command -v gh >/dev/null && { echo "gh"; return 0; }
  command -v gh.exe >/dev/null && { echo "gh.exe"; return 0; }
  return 1
}

GH_CMD=$(resolve_gh) || exit 1

sanitize_files() {
  [[ -f "$INPUT_FILE" ]] && sed -i 's/\r//g' "$INPUT_FILE"
  [[ -f "$PROTECTED_FILE" ]] && sed -i 's/\r//g' "$PROTECTED_FILE"
}

delete_forks() {
  mapfile -t repos < "$INPUT_FILE"

  > "$INPUT_FILE"

  for repo_raw in "${repos[@]}"; do
    local repo=$(echo "$repo_raw" | xargs)
    [[ -n "$repo" ]] || continue

    local success=false

    if ! "$GH_CMD" repo view "$repo" >/dev/null 2>&1; then
      echo "$repo: Already deleted."
      success=true
    else
      echo "Deleting $repo..."
      if "$GH_CMD" repo delete "$repo" --yes < /dev/null; then
        success=true
      else
        echo "Failed to delete $repo."
      fi
    fi

    if [ "$success" = true ]; then
      echo "$repo" >> "$DELETED_FILE"
    else
      echo "$repo" >> "$INPUT_FILE"
    fi
  done
}

main() {
  sanitize_files

  if [[ ! -f "$INPUT_FILE" ]] || [[ ! -s "$INPUT_FILE" ]]; then
    echo "nothing do delete, run mark_forks_for_deletions.sh first"
    exit 1
  fi

  echo "Current Deletion List:"
  cat "$INPUT_FILE"
  echo ""
  read -p "Confirm deletion? (y/N): " confirm < /dev/tty
  [[ "$confirm" =~ ^[Yy]$ ]] || exit 1

  delete_forks
  echo "Completed."
}

main