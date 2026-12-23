#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

main() {
    require_cmd shellcheck

    local failed=0
    local count=0
    local script

    cd "$ROOT_DIR"

    log "Checking shell scripts"

    while IFS= read -r -d '' script; do
        count=$((count + 1))

        log "Checking $script"

        if ! bash -n "$script"; then
            warn "Syntax check failed: $script"
            failed=$((failed + 1))
            continue
        fi

        if ! shellcheck -x -P SCRIPTDIR "$script"; then
            warn "ShellCheck failed: $script"
            failed=$((failed + 1))
        fi
    done < <(
        find . \
            \( -name ".git" -o -name ".private" \) -prune \
            -o -type f -name "*.sh" -print0
    )

    log "Checked $count shell scripts"

    if (( failed > 0 )); then
        fail "$failed scripts failed validation"
    fi

    ok "All shell scripts passed validation"
}

main "$@"
