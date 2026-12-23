#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

main() {
  require_cmd curl

  if [[ -z "${GITHUB_TOKEN:-}" && -r "$ROOT_DIR/.env" ]]; then
    # shellcheck source=/dev/null
    source "$ROOT_DIR/.env"
  fi

  if [[ -z "${GITHUB_TOKEN:-}" ]]; then
    warn "GITHUB_TOKEN is not configured"
    return 1
  fi

  local owner="longpdo"
  local repositories=(
    "longpdo.github.io"
    "neumorphism"
  )

  local repo
  local status
  local failed=0

  log "Triggering GitHub Pages builds"

  for repo in "${repositories[@]}"; do
    log "Requesting build for $repo"

    if status="$(
      printf 'Authorization: Bearer %s\n' "$GITHUB_TOKEN" |
        curl --disable \
          --silent \
          --show-error \
          --connect-timeout 10 \
          --max-time 60 \
          --output /dev/null \
          --write-out '%{http_code}' \
          --request POST \
          --header @- \
          --header 'Accept: application/vnd.github+json' \
          "https://api.github.com/repos/$owner/$repo/pages/builds"
    )" && [[ "$status" == "201" ]]; then
      ok "Build queued for $repo"
    else
      warn "Build request failed for $repo (HTTP ${status:-unknown})"
      failed=$((failed + 1))
    fi
  done

  if (( failed > 0 )); then
    warn "$failed build requests failed"
    return 1
  fi

  ok "All GitHub Pages builds requested"
}

main "$@"
