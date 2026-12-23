#!/usr/bin/env bash

set -euo pipefail

# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/common.sh"

is_configured() {
    local membership

    membership="$(dseditgroup -o checkmember -m user admin 2>/dev/null)" ||
        return 1

    [[ "$membership" == yes\ * ]] || return 1

    if [[ -d /opt/homebrew ]]; then
        [[ "$(stat -f '%Su' /opt/homebrew)" == "user" ]] ||
            return 1

        [[ -w /opt/homebrew ]] || return 1
    fi

    return 0
}

main() {
    require_macos
    require_non_root

    [[ "$(id -un)" == "user" ]] ||
        fail "Run this script as user"

    if is_configured; then
        ok "Wolf user account already configured"
        return 0
    fi

    log "Configuring Wolf user account"

    local response

    read -r -p "Change user password? [y/N] " response

    case "$response" in
        [yY]|[yY][eE][sS])
            passwd
            ;;
    esac

    log "Authenticating as admin"

    # Variables are intentionally expanded by the admin shell.
    # shellcheck disable=SC2016
    su - admin -c '
        set -e

        printf "Change admin password? [y/N] "
        read -r response

        case "$response" in
            [yY]|[yY][eE][sS])
                passwd
                ;;
        esac

        sudo -v

        sudo dseditgroup -o edit -a user -t user admin

        if [ -d /opt/homebrew ]; then
            sudo chown -R user /opt/homebrew
        fi
    '

    is_configured ||
        fail "Wolf user configuration verification failed"

    ok "Wolf user configuration complete"

    log "Restart macOS before continuing the bootstrap"
}

main "$@"
