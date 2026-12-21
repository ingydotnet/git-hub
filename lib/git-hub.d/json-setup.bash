set -e

source json.bash

get-var json-lib
if [[ $json_lib ]]; then
  source "$json_lib"
fi


#------------------------------------------------------------------------------
# JSON support functions:
#------------------------------------------------------------------------------
# Format a JSON object from an input list of key/value pairs.
# Values that are already JSON (null, true, false, integers, or arrays and
# objects from json-dump-array/json-dump-object) are inserted as is. Other
# values are strings, even when they start with a bracket like "[WIP] ...".
json-dump-object() (
  json='{' value=
  regex='^(null|true|false|[0-9]+|\[]|\{}|\[".*]|\{".*})$'
  while [[ $# -gt 0 ]]; do
    if [[ $2 =~ $regex ]]; then
      json="$json\"$1\":$2"
    else
      json-escape "$2" value
      json="$json\"$1\":\"$value\""
    fi
    shift; shift || true
    if [[ $# -gt 0 ]]; then
      json=$json,
    fi
  done
  json="$json}"
  echo "$json"
)

json-escape() {
  local escaped= back='\'
  escaped=${1//\\/$back$back}
  escaped=${escaped//\"/$back\"}
  escaped=${escaped//$'\t'/${back}t}
  escaped=${escaped//$'\n'/${back}n}
  printf -v "$2" %s "$escaped"
}

json-dump-array() (
  json='['
  while [[ $# -gt 0 ]]; do
    json="$json\"$1\""
    shift
    if [[ $# -gt 0 ]]; then
      json=$json,
    fi
  done
  json="$json]"
  echo "$json"
)

# Format a JSON object from an array.
json-dump-object-pairs() (
  regex='(^\[|^null$|^[0-9]+$)'
  json='{'
  for ((i = 0; i < ${#pairs[@]}; i = i+2)); do
    value=${pairs[$((i+1))]}
    value=${value//\"/\\\"}
    if [[ $value =~ $regex ]]; then
      json="$json\"${pairs[$i]}\":$value"
    else
      json="$json\"${pairs[$i]}\":\"$value\""
    fi
    if [[ $((${#pairs[@]} - $i)) -gt 2 ]]; then
      json=$json,
    fi
  done
  json="$json}"
  echo "$json"
)

pretty-json-list() (
  if [[ $key_prefix ]]; then
    num=$(JSON.object "$key_prefix" - | tail -n1 | cut -d '/' -f2)
  else
    num=$(JSON.cache | tail -n1 | cut -d '/' -f2)
  fi
  keys=("$@")
  if [[ -z $num ]]; then
      num=-1
  fi

  echo '['
  for (( i = 0; i <= $num; i++)); do
    first_line=1
    echo -n '  {'
    for (( j = 0; j < ${#keys[@]}; j++)); do
      key=${keys[$j]}
      key=${key//__/\/}
      value=$(JSON.get "$key_prefix/$i/$key" - || true)
      if [[ $value ]]; then
        if (( $first_line )); then
          echo ""
        else
          echo ,
        fi
        printf "    \"%s\": %s" "$key" "$value"
        first_line=0
      fi
    done
    echo -n $'\n''  }'
    if [[ $i -lt $num ]]; then
      echo ,
    else
      echo
    fi
  done
  echo ']'
)

pretty-json-object() (
  keys=("$@")

  first_line=1
  echo -n '{'
  for (( i = 0; i < ${#keys[@]}; i++)); do
    key=${keys[$i]}
    key=${key//__/\/}
    value=$(JSON.get "/$key" - || true)
    if [[ $value ]]; then
      if (( $first_line )); then
        echo ""
      else
        echo ,
      fi
      printf "    \"%s\": %s" "$key" "$value"
      first_line=0
    fi
  done
  echo $'\n''}'
)

json-var-list() {
  local fields=$@
  while IFS='\n' read -r line; do
    [[ -z $line ]] && break
    if [[ $line =~ ^$key_prefix/([0-9]+)/([^\	]+)\	(.*) ]]; then
      local value=${BASH_REMATCH[3]}
      # XXX This should use `JSON.get -a`
      [[ $value == null ]] && value=''
      value=${value#\"}
      value=${value%\"}
      value="${value//\\n/$'\n'}"
      value="${value//\\t/$'\t'}"
      value=${value//\\\"/\"}
      value=${value//\\\\/\\}
      key=${BASH_REMATCH[2]}_${BASH_REMATCH[1]}
      key=${key//\//__}
      printf -v "$key" %s "$value"
    else
      die "Unexpected line '$line'"
    fi
  done < <(
    echo "$JSON__cache" |
      grep -E "^$key_prefix/[0-9]+/(${fields// /|})\b" || echo ''
  )
}

json-prune-cache() {
  JSON__cache=$(echo "$JSON__cache" | grep -E "$1" || echo '')
}

json-prune-hash() {
  local fields=$@
  fields=${fields//__/\/}
  json-prune-cache "^/(${fields// /|})\b"
}

# vim: set lisp:
