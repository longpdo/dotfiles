#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

check_executable() {
    local script="$1"
    local mode

    # Library scripts are sourced, not executed.
    [[ "$script" == ./lib/* ]] && return 0

    if [[ ! -x "$script" ]]; then
        warn "Script not executable: $script"
        return 1
    fi

    mode="$(git ls-files --stage -- "$script" | awk 'NR == 1 {print $1}')"

    if [[ -n "$mode" && "$mode" != "100755" ]]; then
        warn "Git executable bit missing: $script"
        return 1
    fi

    return 0
}

check_bootstrap_references() {
    local bootstrap
    local line
    local target
    local failed=0

    # shellcheck disable=SC2016
    local pattern='^[[:space:]]*run[[:space:]]+"\$SCRIPT_DIR/([^"]+)"([[:space:]]|$)'

    for bootstrap in ./bootstrap/bootstrap-*.sh; do
        [[ -f "$bootstrap" ]] || continue

        while IFS= read -r line || [[ -n "$line" ]]; do
            if [[ "$line" =~ $pattern ]]; then
                target="${bootstrap%/*}/${BASH_REMATCH[1]}"

                if [[ ! -f "$target" ]]; then
                    warn "Missing script in $bootstrap: $target"
                    failed=1
                elif [[ ! -x "$target" ]]; then
                    warn "Non-executable script in $bootstrap: $target"
                    failed=1
                fi
            fi
        done < "$bootstrap"
    done

    return "$failed"
}

main() {
    require_cmd shellcheck
    require_cmd git

    local failed=0
    local count=0
    local script
    local invalid

    cd "$ROOT_DIR"

    log "Checking shell scripts"

    while IFS= read -r -d '' script; do
        count=$((count + 1))
        invalid=0

        log "Checking $script"

        if ! check_executable "$script"; then
            invalid=1
        fi

        if ! bash -n "$script"; then
            warn "Syntax check failed: $script"
            invalid=1
        elif ! shellcheck -x -P SCRIPTDIR "$script"; then
            warn "ShellCheck failed: $script"
            invalid=1
        fi

        failed=$((failed + invalid))
    done < <(
        find . \
            \( -name ".git" -o -name ".private" \) -prune \
            -o -type f -name "*.sh" -print0
    )

    log "Checked $count shell scripts"
    log "Checking bootstrap script references"

    if ! check_bootstrap_references; then
        fail "Bootstrap script reference validation failed"
    fi

    if (( failed > 0 )); then
        fail "$failed scripts failed validation"
    fi

    ok "All shell scripts and bootstrap references passed validation"
}

main "$@"
