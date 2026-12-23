#!/usr/bin/env bash

set -euo pipefail
umask 077

REMOTE="origin"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

usage() {
    echo "Usage:"
    echo "  $(basename "$0") <service> [services-dir]"
}

detect_default_branch() {
    local repo="$1"
    local remote="$2"

    git -C "$repo" ls-remote --symref "$remote" HEAD |
        awk '
            $1 == "ref:" && $2 ~ /^refs\/heads\// {
                sub("^refs/heads/", "", $2)
                print $2
            }
        '
}

cleanup_exported_repo() {
    local repo="$1"

    # Exclude unnecessary directories.
    find "$repo" -type d \
        \( \
            -name ".git" \
            -o -name ".idea" \
            -o -name ".gradle" \
            -o -name "target" \
            -o -name "build" \
            -o -name "node_modules" \
            -o -name "dist" \
            -o -name "out" \
            -o -name "coverage" \
            -o -name "logs" \
            -o -name "tmp" \
            -o -name "temp" \
        \) \
        -prune \
        -exec rm -rf {} +

    # Generated / temporary / potentially sensitive files.
    find "$repo" \( -type f -o -type l \) \
        \( \
            -name "*.class" \
            -o -name "*.jar" \
            -o -name "*.war" \
            -o -name "*.log" \
            -o -name "*.tmp" \
            -o -name "*.swp" \
            -o -name ".DS_Store" \
            -o -name ".env" \
            -o -name ".env.*" \
            -o -name "*.key" \
            -o -name "*.pem" \
            -o -name "*.p12" \
            -o -name "*.pfx" \
            -o -name "*.jks" \
            -o -name "*.keystore" \
            -o -name "id_rsa" \
            -o -name "id_ed25519" \
            -o -name ".netrc" \
            -o -name ".npmrc" \
            -o -name ".htpasswd" \
        \) \
        -delete
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage
    exit 1
fi

SERVICE="$1"

if ! SERVICES_DIR="$(cd -- "${2:-$SCRIPT_DIR}" && pwd -P)"; then
    echo "ERROR: invalid services directory." >&2
    exit 1
fi

EXPORT_DIR="$SERVICES_DIR/.chatgpt-exports"

if [[ ! "$SERVICE" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]]; then
    echo "ERROR: invalid service name." >&2
    exit 1
fi

SERVICE_DIR="$SERVICES_DIR/$SERVICE"

if [[ ! -d "$SERVICE_DIR" ]]; then
    echo "Error: service '$SERVICE' does not exist."
    echo
    echo "Available services:"

    find "$SERVICES_DIR" \
        -mindepth 1 \
        -maxdepth 1 \
        -type d \
        ! -name ".chatgpt-exports" \
        -exec basename {} \; |
        sort

    exit 1
fi

if ! command -v gitleaks >/dev/null 2>&1; then
    echo "ERROR: Gitleaks is required for secret scanning." >&2
    exit 1
fi

mkdir -p "$EXPORT_DIR"

TEMP_DIR="$(
    mktemp -d "$EXPORT_DIR/.zip-service.XXXXXX"
)"

trap 'rm -rf "$TEMP_DIR"' EXIT

SNAPSHOT_ROOT="$TEMP_DIR/$SERVICE"
mkdir -p "$SNAPSHOT_ROOT"

MANIFEST="$SNAPSHOT_ROOT/_SNAPSHOT.md"

{
    echo "# Service Snapshot"
    echo
    echo "Service: $SERVICE"
    echo "Created: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    echo
    echo "## Repositories"
    echo
} > "$MANIFEST"

repo_count=0

echo
echo "=================================================="
echo "Creating ChatGPT snapshot"
echo "=================================================="
echo "Service: $SERVICE"
echo

for repo in "$SERVICE_DIR"/*; do

    [[ -d "$repo" ]] || continue

    if [[ ! -e "$repo/.git" ]]; then
        echo "Skipping non-Git directory:"
        echo "  $(basename "$repo")"
        continue
    fi

    repo_count=$((repo_count + 1))

    repo_name="$(basename "$repo")"

    echo "--------------------------------------------------"
    echo "Repository: $repo_name"

    if ! git -C "$repo" remote get-url "$REMOTE" \
        >/dev/null 2>&1; then

        echo "ERROR: remote '$REMOTE' does not exist."
        exit 1
    fi

    echo "Fetching $REMOTE..."

    git -C "$repo" fetch \
        --prune \
        "$REMOTE"

    if ! default_branch="$(detect_default_branch "$repo" "$REMOTE")" ||
        [[ -z "$default_branch" ]]; then
        echo "ERROR: could not detect default branch." >&2
        exit 1
    fi

    remote_ref="refs/remotes/$REMOTE/$default_branch"

    if ! commit="$(git -C "$repo" rev-parse --verify "$remote_ref^{commit}" 2>/dev/null)"; then
        echo "ERROR: remote branch '$REMOTE/$default_branch' does not exist." >&2
        exit 1
    fi

    commit_short="$(git -C "$repo" rev-parse --short "$commit")"

    commit_date="$(git -C "$repo" log -1 --format='%cI' "$commit")"

    echo "Default branch: $default_branch"
    echo "Snapshot commit: $commit_short"

    destination="$SNAPSHOT_ROOT/$repo_name"

    mkdir -p "$destination"

    #
    # Export directly from the latest remote default branch.
    #
    # The local working tree is NEVER modified.
    #
    git -C "$repo" archive "$commit" |
        tar -x -C "$destination"

    cleanup_exported_repo "$destination"

    {
        echo "### $repo_name"
        echo
        echo "- Branch: \`$default_branch\`"
        echo "- Commit: \`$commit\`"
        echo "- Commit date: $commit_date"
        echo
    } >> "$MANIFEST"

    echo "Exported."
done

if [[ "$repo_count" -eq 0 ]]; then
    echo
    echo "ERROR: no Git repositories found in:"
    echo "  $SERVICE_DIR"
    exit 1
fi

echo
echo "=================================================="
echo "Scanning snapshot for secrets"
echo "=================================================="

if gitleaks dir \
    --redact=100 \
    --verbose \
    --no-banner \
    --exit-code 10 \
    "$SNAPSHOT_ROOT"; then

    echo "No secrets detected."
else
    status=$?

    if [[ "$status" -eq 10 ]]; then
        echo "ERROR: potential secrets detected." >&2
    else
        echo "ERROR: secret scanning failed (exit code $status)." >&2
    fi

    echo "Export aborted. Previous archive remains unchanged." >&2
    exit 1
fi

ZIP_FILE="$EXPORT_DIR/$SERVICE.zip"
TEMP_ZIP="$TEMP_DIR/$SERVICE.zip"

echo
echo "=================================================="
echo "Creating ZIP"
echo "=================================================="

(
    cd "$TEMP_DIR"
    zip -qry "$TEMP_ZIP" "$SERVICE"
)

# Verify archive integrity before replacing the previous export.
unzip -tq "$TEMP_ZIP" >/dev/null

mv -f "$TEMP_ZIP" "$ZIP_FILE"

echo
echo "=================================================="
echo "Snapshot completed"
echo "=================================================="
echo
echo "Service:"
echo "  $SERVICE"
echo
echo "Repositories:"
echo "  $repo_count"
echo
echo "ZIP:"
echo "  $ZIP_FILE"
echo
echo "Size:"
du -h "$ZIP_FILE"
