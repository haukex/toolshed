#!/bin/bash
set -euxo pipefail
script_dir="$( CDPATH='' cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" && pwd )"
#                        \^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^/
# or just this part to change the cwd to the script's directory ^^^
echo "script_dir=$script_dir"

temp_dir="$( mktemp --directory )"
trap 'set +ex; popd >/dev/null; rm -rf -- "$temp_dir"' EXIT
pushd "$temp_dir" >/dev/null

# NOTE only one "trap ... EXIT" per script!
#temp_file="$( mktemp )"
#trap 'set +ex; rm -f -- "$temp_file"' EXIT

# Arrays:
some_array=( "foo" "bar" "quz" )  # or e.g. `gz_files=(*.gz)`
some_array+=("pushed")
unset 'some_array[-1]'  # pop
echo "${some_array[@]}" len=${#some_array[@]}
# loop over elements, indices, and reversed, respectively:
for elem in "${some_array[@]}"; do echo "$elem"; done
for i in "${!some_array[@]}"; do echo "$i: ${some_array[i]}"; done
for (( i=${#some_array[@]}-1 ; i>=0 ; i-- )); do echo "$i: ${some_array[i]}"; done

set +x
read -n 1 -r -p "ARE YOU SURE? [yN] " REPLY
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

# Note: parallelizing with xargs:
# printf 'something\0nul\0separated' | xargs -0 -r -n 1 -P 4 echo

# Sources:
# https://vaneyckt.io/posts/safer_bash_scripts_with_set_euxo_pipefail/
# https://stackoverflow.com/a/246128
# https://stackoverflow.com/a/29835459
