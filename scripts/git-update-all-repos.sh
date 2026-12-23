#!/usr/bin/env bash

set -u

REMOTE="origin"
DRY_RUN=false
ROOT_DIR="."

processed_count=0
skipped_count=0
error_count=0
error_repo_count=0
dirty_count=0
switched_count=0
updated_count=0

declare -a ERROR_REPOS=()
declare -a ERROR_REASONS=()

current_repo=""
current_stash_hash=""
current_original_branch=""
REPO_HAD_ERROR=false

usage() {
    cat <<EOF_USAGE
Usage:
  $(basename "$0") [--dry-run] [DIRECTORY]

Options:
  --dry-run    Show what would be done without changing any repository.
  -h, --help   Show this help message.

Examples:
  $(basename "$0") ~/projects
  $(basename "$0") --dry-run ~/projects
  $(basename "$0") -- ./directory-starting-with-dash
EOF_USAGE
}

log() {
    printf '%s\n' "$*"
}

run() {
    if [[ "$DRY_RUN" == true ]]; then
        printf '[dry-run]'
        printf ' %q' "$@"
        printf '\n'
        return 0
    fi

    "$@"
}

record_error() {
    local reason="$1"

    error_count=$((error_count + 1))
    REPO_HAD_ERROR=true
    ERROR_REPOS+=("$current_repo")
    ERROR_REASONS+=("$reason")
}

finish_repository() {
    if [[ "$REPO_HAD_ERROR" == true ]]; then
        error_repo_count=$((error_repo_count + 1))
    fi

    current_repo=""
    current_stash_hash=""
    current_original_branch=""
    REPO_HAD_ERROR=false
}

find_stash_ref() {
    local repo="$1"
    local stash_hash="$2"

    git -C "$repo" stash list --format='%H %gd' |
        awk -v hash="$stash_hash" '
            $1 == hash {
                print $2
                exit
            }
        '
}

restore_stash() {
    local repo="$1"
    local stash_hash="$2"
    local stash_ref

    [[ -n "$stash_hash" ]] || return 0

    if [[ "$DRY_RUN" == true ]]; then
        log "[dry-run] Restore the automatically created stash."
        return 0
    fi

    log "Restoring local changes..."

    if ! git -C "$repo" stash apply "$stash_hash"; then
        log "Error: restoring the stash produced conflicts."
        log "The stash was preserved."
        return 1
    fi

    stash_ref="$(find_stash_ref "$repo" "$stash_hash")"

    if [[ -z "$stash_ref" ]]; then
        log "Warning: changes were restored, but the stash entry could not be found."
        return 2
    fi

    if ! git -C "$repo" stash drop "$stash_ref"; then
        log "Warning: changes were restored, but $stash_ref could not be dropped."
        return 2
    fi

    log "Local changes restored."
    return 0
}

detect_default_branch() {
    local repo="$1"
    local remote="$2"
    local remote_head
    local default_branch

    # Fast path: use the locally cached remote HEAD reference.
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

    # Fallback: contact the remote only if no cached reference exists.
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

has_unfinished_operation() {
    local repo="$1"
    local git_dir

    git_dir="$(git -C "$repo" rev-parse --absolute-git-dir 2>/dev/null)" ||
        return 1

    [[ -d "$git_dir/rebase-merge" ]] ||
        [[ -d "$git_dir/rebase-apply" ]] ||
        [[ -f "$git_dir/MERGE_HEAD" ]] ||
        [[ -f "$git_dir/CHERRY_PICK_HEAD" ]] ||
        [[ -f "$git_dir/REVERT_HEAD" ]] ||
        [[ -f "$git_dir/BISECT_LOG" ]]
}

# Invoked indirectly via trap on SIGINT and SIGTERM.
# shellcheck disable=SC2329
handle_interrupt() {
    printf '\nInterrupted.\n' >&2

    if [[ -n "$current_repo" ]]; then
        printf 'Current repository: %s\n' "$current_repo" >&2
    fi

    if [[ -n "$current_original_branch" ]]; then
        printf 'Original branch: %s\n' "$current_original_branch" >&2
    fi

    if [[ -n "$current_stash_hash" ]]; then
        printf 'Local work is preserved in stash commit: %s\n' \
            "$current_stash_hash" >&2
    fi

    printf 'Inspect the repository state before rerunning the script.\n' >&2
    exit 130
}

print_summary() {
    local index

    log ""
    log "=================================================="
    log "Summary"
    log "=================================================="
    printf '%-39s %d\n' "Repositories processed:" "$processed_count"

    if [[ "$DRY_RUN" == true ]]; then
        printf '%-39s %d\n' \
            "Repositories that would be updated:" "$updated_count"
        printf '%-39s %d\n' \
            "Repositories that would switch:" "$switched_count"
    else
        printf '%-39s %d\n' "Repositories updated:" "$updated_count"
        printf '%-39s %d\n' "Repositories switched:" "$switched_count"
    fi

    printf '%-39s %d\n' \
        "Repositories with local changes:" "$dirty_count"
    printf '%-39s %d\n' "Repositories skipped:" "$skipped_count"
    printf '%-39s %d\n' "Repositories with errors:" "$error_repo_count"
    printf '%-39s %d\n' "Error events:" "$error_count"

    if [[ "$error_count" -gt 0 ]]; then
        log ""
        log "Errors requiring attention:"

        for ((index = 0; index < ${#ERROR_REPOS[@]}; index++)); do
            printf '  - %s\n' "${ERROR_REPOS[$index]}"
            printf '    %s\n' "${ERROR_REASONS[$index]}"
        done
    fi

    if [[ "$DRY_RUN" == true ]]; then
        log ""
        if [[ "$error_count" -eq 0 ]]; then
            log "Dry run completed. No repositories were changed."
        else
            log "Dry run completed with errors. No repositories were changed."
        fi
    elif [[ "$error_count" -eq 0 ]]; then
        log ""
        log "Update completed successfully."
    else
        log ""
        log "Update completed with errors."
    fi
}

process_repository() {
    local repo="$1"
    local current_branch
    local default_branch
    local has_changes=false
    local stash_hash=""
    local stash_message
    local switched_branch=false
    local update_succeeded=true
    local restore_status=0

    REPO_HAD_ERROR=false
    current_repo="$repo"
    current_stash_hash=""
    current_original_branch=""

    processed_count=$((processed_count + 1))

    log ""
    log "=================================================="
    log "Repository: $repo"
    log "=================================================="

    if has_unfinished_operation "$repo"; then
        log "Skipping: unfinished merge, rebase, cherry-pick, revert, or bisect."
        skipped_count=$((skipped_count + 1))
        record_error "Unfinished merge, rebase, cherry-pick, revert, or bisect."
        finish_repository
        return
    fi

    current_branch="$(
        git -C "$repo" symbolic-ref --quiet --short HEAD 2>/dev/null || true
    )"

    if [[ -z "$current_branch" ]]; then
        log "Skipping: detached HEAD."
        skipped_count=$((skipped_count + 1))
        record_error "Repository is in detached HEAD state."
        finish_repository
        return
    fi

    current_original_branch="$current_branch"

    if ! git -C "$repo" remote get-url "$REMOTE" >/dev/null 2>&1; then
        log "Skipping: remote '$REMOTE' does not exist."
        skipped_count=$((skipped_count + 1))
        record_error "Remote '$REMOTE' does not exist."
        finish_repository
        return
    fi

    default_branch="$(detect_default_branch "$repo" "$REMOTE" || true)"

    if [[ -z "$default_branch" ]]; then
        log "Skipping: could not detect the default branch for '$REMOTE'."
        skipped_count=$((skipped_count + 1))
        record_error "Could not detect the default branch for '$REMOTE'."
        finish_repository
        return
    fi

    log "Current branch: $current_branch"
    log "Default branch: $default_branch"

    if [[ "$DRY_RUN" == true ]]; then
        run git -C "$repo" fetch --prune "$REMOTE"
    else
        log "Fetching from $REMOTE..."

        if ! git -C "$repo" fetch --prune "$REMOTE"; then
            log "Error: fetch failed."
            record_error "Fetch from '$REMOTE' failed."
            finish_repository
            return
        fi
    fi

    if [[ "$DRY_RUN" == false ]] &&
        ! git -C "$repo" show-ref \
            --verify \
            --quiet \
            "refs/remotes/$REMOTE/$default_branch"; then
        log "Error: $REMOTE/$default_branch does not exist after fetching."
        record_error "Remote-tracking branch '$REMOTE/$default_branch' does not exist after fetching."
        finish_repository
        return
    fi

    if [[ -n "$(git -C "$repo" status --porcelain)" ]]; then
        has_changes=true
        dirty_count=$((dirty_count + 1))
    fi

    if [[ "$has_changes" == true ]]; then
        log "Saving staged, unstaged, and untracked changes..."

        if [[ "$DRY_RUN" == true ]]; then
            run git -C "$repo" stash push \
                --include-untracked \
                --message "automatic-default-branch-update"
            stash_hash="dry-run-stash"
        else
            stash_message="automatic-default-branch-update $(date -Iseconds)"

            if ! git -C "$repo" stash push \
                --include-untracked \
                --message "$stash_message"; then
                log "Error: local changes could not be stashed."
                record_error "Local staged, unstaged, or untracked changes could not be stashed."
                finish_repository
                return
            fi

            stash_hash="$(
                git -C "$repo" rev-parse --verify refs/stash 2>/dev/null || true
            )"

            if [[ -z "$stash_hash" ]]; then
                log "Error: the newly created stash could not be identified."
                record_error "The newly created stash could not be identified."
                finish_repository
                return
            fi

            current_stash_hash="$stash_hash"
        fi
    else
        log "Working tree is clean."
    fi

    if [[ "$current_branch" != "$default_branch" ]]; then
        log "Switching from $current_branch to $default_branch..."

        if git -C "$repo" show-ref \
            --verify \
            --quiet \
            "refs/heads/$default_branch"; then

            if ! run git -C "$repo" switch "$default_branch"; then
                log "Error: could not switch to $default_branch."
                record_error "Could not switch from '$current_branch' to '$default_branch'."

                restore_stash "$repo" "$stash_hash"
                restore_status=$?
                if [[ "$restore_status" -eq 1 ]]; then
                    record_error "Stashed changes conflicted while restoring after the branch switch failed."
                    log "Repository requires manual attention."
                elif [[ "$restore_status" -eq 2 ]]; then
                    record_error "Changes were restored after the branch switch failed, but the automatic stash could not be removed."
                    log "Repository requires manual attention."
                fi

                finish_repository
                return
            fi
        else
            log "Local branch $default_branch does not exist."
            log "Creating it from $REMOTE/$default_branch..."

            if ! run git -C "$repo" switch \
                --create "$default_branch" \
                --track "$REMOTE/$default_branch"; then
                log "Error: could not create $default_branch."
                record_error "Could not create local branch '$default_branch' from '$REMOTE/$default_branch'."

                restore_stash "$repo" "$stash_hash"
                restore_status=$?
                if [[ "$restore_status" -eq 1 ]]; then
                    record_error "Stashed changes conflicted while restoring after branch creation failed."
                    log "Repository requires manual attention."
                elif [[ "$restore_status" -eq 2 ]]; then
                    record_error "Changes were restored after branch creation failed, but the automatic stash could not be removed."
                    log "Repository requires manual attention."
                fi

                finish_repository
                return
            fi
        fi

        switched_branch=true
        switched_count=$((switched_count + 1))
    fi

    log "Updating $default_branch from $REMOTE/$default_branch..."

    if ! run git -C "$repo" merge \
        --ff-only \
        "$REMOTE/$default_branch"; then
        log "Error: fast-forward update failed."
        update_succeeded=false
        record_error "Fast-forward update from '$REMOTE/$default_branch' failed."
    else
        updated_count=$((updated_count + 1))
    fi

    # Return to the original branch only when local changes were stashed.
    # A clean feature branch is intentionally left on the updated default branch.
    if [[ "$switched_branch" == true && "$has_changes" == true ]]; then
        log "Returning to $current_branch to restore local work..."

        if ! run git -C "$repo" switch "$current_branch"; then
            log "Error: could not return to $current_branch."
            record_error "Could not return from '$default_branch' to original branch '$current_branch'."

            if [[ -n "$stash_hash" ]]; then
                if [[ "$DRY_RUN" == true ]]; then
                    log "[dry-run] Local changes would remain in the automatic stash."
                else
                    log "Local changes remain safely stored in stash commit $stash_hash."
                fi
            fi

            finish_repository
            return
        fi
    elif [[ "$switched_branch" == true ]]; then
        log "Working tree was clean; staying on $default_branch."
    fi

    restore_stash "$repo" "$stash_hash"
    restore_status=$?

    if [[ "$restore_status" -eq 1 ]]; then
        record_error "Stashed changes conflicted while being restored."
        log "Repository requires manual attention."
    elif [[ "$restore_status" -eq 2 ]]; then
        record_error "Changes were restored, but the automatic stash could not be removed."
        log "Repository requires manual attention."
    else
        current_stash_hash=""
    fi

    if [[ "$DRY_RUN" == true ]]; then
        log "Dry-run check completed for this repository."
    elif [[ "$update_succeeded" == true && "$restore_status" -eq 0 ]]; then
        log "Finished successfully."
    elif [[ "$update_succeeded" == false ]]; then
        log "Finished, but the default branch was not updated."
    else
        log "Finished with a warning that requires manual attention."
    fi

    finish_repository
}

trap handle_interrupt INT TERM

root_dir_set=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        --)
            shift

            if [[ $# -gt 1 ]]; then
                printf 'Too many directory arguments.\n\n' >&2
                usage >&2
                exit 1
            fi

            if [[ $# -eq 1 ]]; then
                ROOT_DIR="$1"
                root_dir_set=true
                shift
            fi

            break
            ;;
        -*)
            printf 'Unknown option: %s\n\n' "$1" >&2
            usage >&2
            exit 1
            ;;
        *)
            if [[ "$root_dir_set" == true ]]; then
                printf 'Too many directory arguments: %s\n\n' "$1" >&2
                usage >&2
                exit 1
            fi

            ROOT_DIR="$1"
            root_dir_set=true
            shift
            ;;
    esac
done

if [[ ! -d "$ROOT_DIR" ]]; then
    printf 'Directory does not exist: %s\n' "$ROOT_DIR" >&2
    exit 1
fi

for repo in "$ROOT_DIR"/*; do
    # Ignore ZIP files, text files, images, and anything else
    # that is not a directory.
    [[ -d "$repo" ]] || continue

    # Ignore normal directories that are not Git repositories.
    if ! git -C "$repo" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        continue
    fi

    process_repository "$repo"
done

current_repo=""
current_stash_hash=""
current_original_branch=""

print_summary

if [[ "$error_count" -gt 0 ]]; then
    exit 1
fi

exit 0
