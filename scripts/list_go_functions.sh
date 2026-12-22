#!/usr/bin/env bash
# lists the functions that a Go program of an image holds, to judge whether it includes the vulnerable code of a module
# the names come from the table that Go writes in every program, and the container is created but never started
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Usage: scripts/list_go_functions.sh <name> <image> <program>" >&2
  exit 1
fi

output="report/$1/go_functions.txt"
mkdir -p "report/$1"
container="$(docker create "$2")"
trap 'docker rm "$container" > /dev/null' EXIT

docker cp "${container}:$3" - | tar -xO | tr '\0' '\n' \
  | LC_ALL=C grep -aE '^[A-Za-z0-9_./%-]+\.[][A-Za-z0-9_.()*·-]+$' | LC_ALL=C sort -u > "$output"

# a Go program always has this function, so its absence means that the table was not read
grep -qx 'main\.main' "$output" || { echo "No table of functions in $3" >&2; exit 1; }
echo "$(wc -l < "$output") names in $3"
