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

prompt_for_deletion() {
  local repo="$1"
  local url="$2"
  local parent="$3"

  echo ""
  echo "Fork:     $url"
  echo "Upstream: $parent"

  is_already_marked "$repo" && {
    echo "Status:   Already marked. Skipping."
    return 0
  }

  is_protected "$repo" && {
    echo "Status:   Protected. Skipping."
    return 0
  }

  read -p "Mark $repo for deletion? (y/N): " choice < /dev/tty

  [[ "$choice" =~ ^[Yy]$ ]] && {
    echo "$repo" >> "$OUTPUT_FILE"
    echo "Added to deletion list."
    return 0
  }

  echo "$repo" >> "$PROTECTED_FILE"
  echo "Added to protected list."
}

main() {
  ensure_files_exist

  local forks
  forks=$(fetch_forks)

  [[ -n "$forks" ]] || {
    echo "No forks found."
    exit 0
  }

  while IFS=$'\t' read -r repo url parent; do
    prompt_for_deletion "$repo" "$url" "$parent"
  done <<< "$forks"

  echo ""
  echo "Saved state."
}

main