#!/usr/bin/env bash

set -euo pipefail
umask 077

REMOTE="origin"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SERVICES_DIR="$SCRIPT_DIR"
EXPORT_DIR="$SERVICES_DIR/.chatgpt-exports"

usage() {
    echo "Usage:"
    echo "  $(basename "$0") <service>"
}

detect_default_branch() {
    local repo="$1"
    local remote="$2"
    local remote_head
    local default_branch

    remote_head="$(
        git -C "$repo" symbolic-ref \
            --quiet \
            --short \
            "refs/remotes/$remote/HEAD" 2>/dev/null || true
    )"

    if [[ "$remote_head" == "$remote/"* ]]; then
        printf '%s\n' "${remote_head#"$remote/"}"
        return 0
    fi

    default_branch="$(
        git -C "$repo" ls-remote --symref "$remote" HEAD 2>/dev/null |
        awk '
            $1 == "ref:" && $2 ~ /^refs\/heads\// {
                sub("^refs/heads/", "", $2)
                print $2
                exit
            }
        '
    )"

    [[ -n "$default_branch" ]] || return 1

    printf '%s\n' "$default_branch"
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

if [[ $# -ne 1 ]]; then
    usage
    exit 1
fi

SERVICE="$1"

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

mkdir -p "$EXPORT_DIR"

TEMP_DIR="$(
    mktemp -d "${TMPDIR:-/tmp}/zip-service.XXXXXX"
)"

trap 'rm -rf "$TEMP_DIR"' EXIT

SNAPSHOT_ROOT="$TEMP_DIR/$SERVICE"
mkdir -p "$SNAPSHOT_ROOT"

MANIFEST="$SNAPSHOT_ROOT/_SNAPSHOT.md"

{
    echo "# Service Snapshot"
    echo
    echo "Service: $SERVICE"
    echo "Created: $(date -Iseconds)"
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

    default_branch="$(
        detect_default_branch "$repo" "$REMOTE"
    )"

    if [[ -z "$default_branch" ]]; then
        echo "ERROR: could not detect default branch."
        exit 1
    fi

    remote_ref="$REMOTE/$default_branch"

    if ! git -C "$repo" show-ref \
        --verify \
        --quiet \
        "refs/remotes/$remote_ref"; then

        echo "ERROR: remote branch '$remote_ref' does not exist."
        exit 1
    fi

    commit="$(
        git -C "$repo" rev-parse "$remote_ref"
    )"

    commit_short="$(
        git -C "$repo" rev-parse --short "$remote_ref"
    )"

    commit_date="$(
        git -C "$repo" log \
            -1 \
            --format='%cI' \
            "$remote_ref"
    )"

    echo "Default branch: $default_branch"
    echo "Snapshot commit: $commit_short"

    destination="$SNAPSHOT_ROOT/$repo_name"

    mkdir -p "$destination"

    #
    # Export directly from the latest remote default branch.
    #
    # The local working tree is NEVER modified.
    #
    git -C "$repo" archive "$remote_ref" |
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
