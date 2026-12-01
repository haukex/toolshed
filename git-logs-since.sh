#!/usr/bin/env bash
set -euo pipefail

# Given a directory that contains git repositories, output the logs
# of those repositories which have commits since the given timestamp.

if (( $# != 2 )); then
    printf 'Usage: %s DIRECTORY SINCE\n' "${0##*/}" >&2
    exit 2
fi

# Give find a directory path and protect relative names that look like options.
case $1 in
    '') directory='' ;;
    /*) directory=$1/ ;;
    *)  directory=./$1/ ;;
esac
since=$2

log_file=$(mktemp -- "${TMPDIR:-/tmp}/git-log-since.XXXXXXXXXX")
trap 'rm -f -- "$log_file"' EXIT

printed=0
find "$directory" -mindepth 1 -maxdepth 1 -print0 |
    while IFS= read -r -d '' repo; do
        [[ -d "$repo" ]] || continue

        # Check for a worktree or a bare repository at this exact path.
        if ! git -C "$repo" rev-parse --resolve-git-dir .git >/dev/null 2>&1; then
            git -C "$repo" rev-parse --resolve-git-dir . >/dev/null 2>&1 || continue
            [[ $(git -C "$repo" rev-parse --is-bare-repository 2>/dev/null) == true ]] || continue
        fi

        git -C "$repo" rev-parse --verify --quiet 'HEAD^{commit}' >/dev/null 2>&1 || continue
        git --no-pager -C "$repo" log --stat --since="$since" >"$log_file"
        [[ -s "$log_file" ]] || continue

        if (( printed )); then
            printf '\n%s\n\n' '--------------------------------------------------------------------------------'
        fi
        printf '# Git Logs for Repository "%s"\n\n' "${repo##*/}"
        cat -- "$log_file"
        printed=1
    done
