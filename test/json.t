#!/usr/bin/env bash

source test/setup
use Test::More

source git-hub
source lib/git-hub.d/json-setup.bash

is "$(json-dump-object title '[WIP] Fix it' body $'[link](url) text\n')" \
  '{"title":"[WIP] Fix it","body":"[link](url) text\n"}' \
  'text starting with a square bracket is a string'

is "$(json-dump-object title '{braces} title' body '["quoted"] text')" \
  '{"title":"{braces} title","body":"[\"quoted\"] text"}' \
  'text starting with a curly brace or JSON-like prefix is a string'

array=$(json-dump-array push issues)
config=$(json-dump-object room test)
is "$(json-dump-object events "$array" config "$config" none '[]')" \
  '{"events":["push","issues"],"config":{"room":"test"},"none":[]}' \
  'JSON arrays and objects are inserted as is'

is "$(json-dump-object active true assignee null issue 42 empty '{}')" \
  '{"active":true,"assignee":null,"issue":42,"empty":{}}' \
  'JSON literals and numbers are inserted as is'

done_testing
