#!/bin/bash
set -euxo pipefail
# https://vaneyckt.io/posts/safer_bash_scripts_with_set_euxo_pipefail/
script_dir="$( CDPATH='' cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" && pwd )"
#              \^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^/
# or just this part to change the cwd to the script's directory ^^^
echo "script_dir=$script_dir"

temp_dir="$( mktemp --directory )"
# NOTE: If $temp_dir is relative and the directory stack is
# unbalanced, this EXIT trap may remove the wrong directory!
trap 'set +ex; popd >/dev/null; rm -rf -- "$temp_dir"' EXIT
pushd "$temp_dir" >/dev/null

# NOTE only one "trap ... EXIT" per script! (later traps replace earlier ones)
#temp_file="$( mktemp )"
#trap 'set +ex; rm -f -- "$temp_file"' EXIT

set +x

# Arrays:
some_array=( "foo" "bar" "quz" )
# or e.g. `gz_files=(*.gz)` (which may result in one array element "*.gz" if no files match!)
some_array+=("pushed")
declare -p some_array  # good for debugging
unset 'some_array[-1]'  # pop
# printf reuses its format string for all arguments (the array argument expands),
# but printf always processes it at least once, even for an empty array!
printf '%q ' "${some_array[@]}"
printf 'len=%d\n' "${#some_array[@]}"
# loop over elements, indices, and reversed, respectively:
for elem in "${some_array[@]}"; do printf '%s\n' "$elem"; done
for i in "${!some_array[@]}"; do echo "$i: ${some_array[i]}"; done
# Assumes contiguous indices (non-sparse) starting at zero
for (( i=${#some_array[@]}-1 ; i>=0 ; i-- )); do echo "$i: ${some_array[i]}"; done

# Note: -n 1 may leave a newline in stdin; also accepts piped input!
read -n 1 -r -p "ARE YOU SURE? [yN] " REPLY || REPLY=
echo
if [[ $REPLY =~ ^[Yy]$ ]]
then
    echo "You said yes."
    # ...
else
    echo "You said no."
fi

printf 'Something\n\nthat\n  # comment\noutputs\n  \nlines' |
    # for NULs (like find -print0): `while IFS= read -r -d '' var_name; do`
    while IFS= read -r var_name || [[ -n $var_name ]]; do
        # skip whitespace-only and comment lines:
        [[ $var_name =~ ^[[:space:]]*($|#) ]] && continue
        printf '<%s>\n' "$var_name"
    done
# NOTE: A while loop fed by a pipeline normally runs in a sub-shell
# (unless lastpipe is active), so variable changes won't persist.
# Alternative: while IFS= read -r line; do ...; done < <(some_command)
# However: pipefail won't propagate failures of some_command here.

# Note: parallelizing with xargs:
# printf '%s\0' something nul separated | xargs -0 -r -n 1 -P 4 printf '%s\n'
