#!/usr/bin/env bash

set -e

source test/setup

use Test::More

# use git-hub
source git-hub

while IFS= read -r file; do
  library=${file##*/}
  if [[ $library =~ ^git-hub ]] || [[ $library =~ \.bash$ ]]; then
    # shellcheck source=/dev/null
    (source "$file" &> /dev/null) && OK=$? || OK=$?
    ok "$OK" "'source $file' works"
  elif [[ $library =~ \.pl$ ]]; then
    (perl -c "$file" &> /dev/null) && OK=$? || OK=$?
    ok "$OK" "'perl -c $file' works"
  fi
done < <(
  shopt -s nullglob
  find lib/git-hub.d plugin/*/lib -type f | sort
)

done_testing

# vim: set ft=sh:
