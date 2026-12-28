#!/bin/bash
set -euo pipefail

usage() { printf 'Usage: %s [-h] [-b] [-p OTHER_PATH] [--] SOME_PATH\n' "${0##*/}"; }
usage_err() { usage >&2; exit 2; }

other_path=..
bool_opt=
while getopts 'hbp:' opt; do
    case "$opt" in
        h) usage; exit 0 ;;
        b) bool_opt=1 ;;
        p)
            other_path="$OPTARG"
            test -d "$other_path" || usage_err
            ;;
        *) usage_err ;;
    esac
done
shift $((OPTIND-1))

[[ $# -eq 1 ]] || usage_err
some_path="$1"
# or for example: some_path=${1-.}  # $1 or default `.`
test -d "$some_path" || usage_err

echo "some_path=$some_path"
echo "other_path=$other_path"
echo "bool_opt=$bool_opt"

set -x
# ...