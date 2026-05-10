#!/bin/bash

OUTPUT_FILE="mark_for_deletion.txt"
PROTECTED_FILE="protected_forks.txt"

resolve_gh() {
  command -v gh >/dev/null && { echo "gh"; return 0; }
  command -v gh.exe >/dev/null && { echo "gh.exe"; return 0; }
  return 1
}

GH_CMD=$(resolve_gh) || {
  echo "GitHub CLI not found in PATH."
  exit 1
}

ensure_files_exist() {
  touch "$OUTPUT_FILE"
  touch "$PROTECTED_FILE"
}

fetch_forks() {
  "$GH_CMD" api graphql --paginate -f query='
    query($endCursor: String) {
      viewer {
        repositories(isFork: true, first: 100, ownerAffiliations: OWNER, after: $endCursor) {
          nodes {
            nameWithOwner
            url
            parent {
              url
            }
          }
          pageInfo {
            hasNextPage
            endCursor
          }
        }
      }
    }
  ' --jq '.data.viewer.repositories.nodes[] | [.nameWithOwner, .url, .parent.url] | @tsv'
}

is_already_marked() {
  local repo="$1"
  grep -q -E "^${repo}[[:space:]]*$" "$OUTPUT_FILE"
}

is_protected() {
  local repo="$1"
  grep -q -E "^${repo}[[:space:]]*$" "$PROTECTED_FILE"
}

print_skipped_forks() {
  local forks="$1"
  while IFS=$'\t' read -r repo url parent; do
    is_already_marked "$repo" && {
      echo "Fork:     $url"
      echo "Upstream: $parent"
      echo "Status:   Already marked. Skipping."
      echo ""
      continue
    }

    is_protected "$repo" && {
      echo "Fork:     $url"
      echo "Upstream: $parent"
      echo "Status:   Protected. Skipping."
      echo ""
      continue
    }
  done <<< "$forks"
}

prompt_single_fork() {
  local repo="$1"
  local url="$2"
  local parent="$3"

  echo "Fork:     $url"
  echo "Upstream: $parent"
  read -p "Mark $repo for deletion? (y/N): " choice < /dev/tty

  [[ "$choice" =~ ^[Yy]$ ]] && {
    echo "$repo" >> "$OUTPUT_FILE"
    echo "Added to deletion list."
    echo ""
    return 0
  }

  echo "$repo" >> "$PROTECTED_FILE"
  echo "Added to protected list."
  echo ""
}

prompt_unprocessed_forks() {
  local forks="$1"
  while IFS=$'\t' read -r repo url parent; do
    is_already_marked "$repo" && continue
    is_protected "$repo" && continue

    prompt_single_fork "$repo" "$url" "$parent"
  done <<< "$forks"
}

print_final_state() {
  echo ""
  echo "PROTECTED"
  cat "$PROTECTED_FILE"

  echo ""
  echo "TO BE DELETED"
  cat "$OUTPUT_FILE"
  echo ""
}

main() {
  ensure_files_exist

  local forks
  forks=$(fetch_forks)

  [[ -n "$forks" ]] || {
    echo "No forks found."
    exit 0
  }

  print_skipped_forks "$forks"
  prompt_unprocessed_forks "$forks"

  echo "Saved state."
  print_final_state
}

main