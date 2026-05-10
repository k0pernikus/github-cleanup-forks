#!/bin/bash

INPUT_FILE="mark_for_deletion.txt"
PROTECTED_FILE="protected_forks.txt"
DELETED_FILE="deleted_forks.txt"

# Trap Ctrl+C (SIGINT) and exit the whole script
cleanup_and_exit() {
  echo -e "\nInterrupt received. Exiting safely..."
  rm -f "${INPUT_FILE}.tmp"
  exit 1
}
trap cleanup_and_exit SIGINT

resolve_gh() {
  command -v gh >/dev/null && { echo "gh"; return 0; }
  command -v gh.exe >/dev/null && { echo "gh.exe"; return 0; }
  return 1
}

GH_CMD=$(resolve_gh) || {
  echo "GitHub CLI not found in PATH."
  exit 1
}

verify_input_file() {
  [[ -f "$INPUT_FILE" && -s "$INPUT_FILE" ]] || {
    echo "Error: No relevant text file found. Run ./mark_forks_for_deletions.sh first."
    exit 1
  }
}

verify_consistency() {
  [[ -f "$PROTECTED_FILE" && -s "$PROTECTED_FILE" ]] || return 0

  local conflicts
  conflicts=$(grep -F -x -f "$PROTECTED_FILE" "$INPUT_FILE")

  [[ -z "$conflicts" ]] || {
    echo "Error: Consistency check failed. Repositories found in both marked and protected lists:"
    echo "$conflicts"
    exit 1
  }
}

confirm_deletion() {
  cat "$INPUT_FILE"
  echo ""
  read -p "Permanently delete these forks? (y/N): " confirm < /dev/tty

  [[ "$confirm" =~ ^[Yy]$ ]] || {
    echo "Aborted."
    exit 0
  }
}

delete_forks() {
  # Load into array to decouple from file edits
  mapfile -t repos < "$INPUT_FILE"

  for repo_raw in "${repos[@]}"; do
    local repo
    repo=$(echo "$repo_raw" | xargs)

    [[ -n "$repo" ]] || continue

    # Pre-check existence
    if ! "$GH_CMD" repo view "$repo" >/dev/null 2>&1; then
      echo "$repo already deleted."
      echo "$repo" >> "$DELETED_FILE"
      grep -v -F -x "$repo" "$INPUT_FILE" > "${INPUT_FILE}.tmp" && mv "${INPUT_FILE}.tmp" "$INPUT_FILE"
      continue
    fi

    echo "Deleting $repo..."
    if "$GH_CMD" repo delete "$repo" --yes < /dev/null; then
      echo "$repo" >> "$DELETED_FILE"
      grep -v -F -x "$repo" "$INPUT_FILE" > "${INPUT_FILE}.tmp" && mv "${INPUT_FILE}.tmp" "$INPUT_FILE"
    else
      echo "Failed to delete $repo. Keeping in list."
    fi
  done
}

main() {
  verify_input_file
  verify_consistency
  confirm_deletion
  delete_forks
  echo "Completed."
}

main