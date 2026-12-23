#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

main() {
    require_cmd rg

    cd "$ROOT_DIR"

    log "Ensuring shell scripts are executable"

    rg --files --null \
        --glob '*.sh' \
        --glob '!lib/**' \
        --glob '!.private/**' |
        while IFS= read -r -d '' script; do
            if [[ ! -x "$script" ]]; then
                chmod +x "./$script"
                changed "$script made executable"
            fi
        done

    ok "Script permissions verified"
}

main "$@"
