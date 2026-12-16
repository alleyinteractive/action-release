#!/usr/bin/env bats

ACTION_FILE="$BATS_TEST_DIRNAME/../action.yml"

@test "every script action.yml runs exists" {
  scripts=$(grep -oE 'scripts/[a-z-]+\.sh' "$ACTION_FILE")
  [ -n "$scripts" ]

  for script in $scripts; do
    [ -f "$BATS_TEST_DIRNAME/../$script" ] || {
      echo "missing $script" >&2
      return 1
    }
  done
}

@test "every script is used by action.yml" {
  for script in "$BATS_TEST_DIRNAME"/../scripts/*.sh; do
    grep -qF "scripts/$(basename "$script")" "$ACTION_FILE" || {
      echo "unused $(basename "$script")" >&2
      return 1
    }
  done
}
