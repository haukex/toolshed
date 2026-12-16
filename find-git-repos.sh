#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

# Print absolute paths of checkout roots and bare repositories.

usage() { printf 'Usage: %s [-0] [--] [directory]\n' "${0##*/}"; }

sep='\n'
while getopts ':0h' option; do
    case $option in
        0) sep='\0' ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
shift $((OPTIND-1))
root=${1-.}  # $1 or default `.`
if (( $# > 1 )) || [[ -z $root ]]; then usage >&2; exit 2; fi

# Avoid inheriting repository locations from a calling Git hook.
unset CDPATH GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_OBJECT_DIRECTORY
git --version >/dev/null || exit 1
[[ $root == /* ]] || root=./$root
cd -P -- "$root" || exit 1

# Note: Searching /some/repo/.git reports /some/repo, which lies outside the specified search directory.
find "$PWD" \( -name .git \( -type d -o -type f -o -type l \) \
            -o -name HEAD \( -type f -o -type l \) \) -print0 |
while IFS= read -r -d '' marker; do
    dir=${marker%/*}  # remove the shortest suffix matching /*; strip the final slash and everything after it
    dir=${dir:-/}  # use / if variable is empty
    if [[ ${marker##*/} == .git ]]; then
        # A git file may point to a linked worktree or submodule's metadata.
        git rev-parse --resolve-git-dir "$marker" >/dev/null 2>&1 || continue
        # At a checkout root the prefix is empty.
        state=$(git -C "$dir" rev-parse --is-inside-work-tree --show-prefix 2>/dev/null) || continue
        [[ $state == true ]] || continue
    else
        # Explicitly target this directory so Git cannot discover an ancestor.
        git rev-parse --resolve-git-dir "$dir" >/dev/null 2>&1 || continue
        # Note: A bare repository without an explicit core.bare setting can be missed because specifying
        # --git-dir changes Git's implicit worktree assumptions; but this is fairly uncommon.
        bare=$(git --git-dir="$dir" rev-parse --is-bare-repository 2>/dev/null) || continue
        [[ $bare == true ]] || continue
    fi
    printf '%s%b' "$dir" "$sep" || exit 1
done
