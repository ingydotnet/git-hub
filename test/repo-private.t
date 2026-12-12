#!/usr/bin/env bash

source test/setup
use Test::More

unset GIT_DIR GIT_HUB_TEST_RUN
test_root=$(mktemp -d /tmp/git-hub-repo-private.XXXXXX)
trap 'rm -rf "$test_root"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_HUB_CONFIG=$test_root/config GIT_HUB_CACHE=$test_root/cache
export request_log=$test_root/request
export response_status=201

git config -f "$GIT_HUB_CONFIG" git-hub.login alice
git config -f "$GIT_HUB_CONFIG" git-hub.api-token test-token
git config -f "$GIT_HUB_CONFIG" git-hub.color always
cd "$test_root"

curl() {
  local method url body headers output errors
  while [[ $# -gt 0 ]]; do
    case $1 in
      --request) method=$2; shift ;;
      https://*) url=$1 ;;
      -d) body=$2; shift ;;
      --dump-header) headers=$2; shift ;;
      --output) output=$2; shift ;;
      --stderr) errors=$2; shift ;;
      --header|--user-agent) shift ;;
    esac
    shift
  done
  printf '%s %s\n%s\n' "$method" "${url#https://api.github.com}" "$body" \
    >> "$request_log"
  printf 'HTTP/2 %s\n\n' "$response_status" > "$headers"
  printf '{"message":"Test response"}\n' > "$output"
  : > "$errors"
}
export -f curl

output=$(git hub repo-new --private personal)
is "$(< "$request_log")" $'POST /user/repos\n{"name":"personal","private":true}' \
  'personal repository uses a JSON boolean'
is "${output%%$'\n'*}" $'\e[34mhttps://github.com/alice/personal\e[0m' \
  'repo-new prints the web URL in blue'

: > "$request_log"
git hub repo-new team/project --private >/dev/null
is "$(< "$request_log")" $'POST /orgs/team/repos\n{"name":"project","private":true}' \
  'organization repository uses a JSON boolean'

: > "$request_log"
git hub repo-new public >/dev/null
is "$(< "$request_log")" $'POST /user/repos\n{"name":"public"}' \
  'repository creation without the flag keeps the original payload'

: > "$request_log"
output=$(git hub repo-init --private local-project 2>&1)
is "$(< "$request_log")" $'POST /user/repos\n{"name":"local-project","private":true}' \
  'repo-init forwards private to repo-new'
is "$(git -C local-project remote get-url origin)" \
  git@github.com:alice/local-project.git 'repo-init installs origin'
blue_url=$'\e[34mhttps://github.com/alice/local-project\e[0m'
is "$(grep -Fxc "$blue_url" <<< "$output")" 1 'repo-init prints one blue URL'
is "$(tail -n 3 <<< "$output")" \
  "+ git remote add origin git@github.com:alice/local-project.git
$blue_url
'git hub repo-init' command successful" 'repo-init prints the URL after origin'

: > "$request_log"
git hub repo-init --private local-project >/dev/null
is "$(< "$request_log")" '' 'an existing remote skips creation'

response_status=403
status=0
git hub repo-init --private denied >/dev/null 2>&1 || status=$?
is "$status" 1 'repo-init propagates a creation failure'
is "$(git -C denied remote)" '' 'failed creation leaves origin unset'
is "$(< "$request_log")" $'POST /user/repos\n{"name":"denied","private":true}' \
  'failed creation makes no public retry'

: > "$request_log"
preview=$(git hub repo-init --private --dryrun preview)
like "$preview" 'Would create a GitHub repository private' \
  'repo-init dry run describes private creation'
is "$(test -e preview && echo present || echo missing)" missing \
  'repo-init dry run leaves the directory untouched'
git hub repo-new --private --dryrun preview >/dev/null 2>&1
is "$(< "$request_log")" '' 'dry runs make no requests'

status=0
message=$(git hub repo --private 2>&1) || status=$?
is "$status" 1 'unrelated commands reject private'
like "$message" 'private requires repo-new or repo-init' 'unsupported flag error'

for subcommand in repo-new repo-init; do
  help=$(git hub help "$subcommand")
  like "$help" "Usage: git hub $subcommand \\[--private\\]" \
    "$subcommand help includes private in usage"
  like "$help" 'Use `--private` to' "$subcommand help explains the flag"
done

done_testing
