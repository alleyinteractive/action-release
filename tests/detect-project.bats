#!/usr/bin/env bats

ACTION_FILE="$BATS_TEST_DIRNAME/../action.yml"

setup() {
  yq '.runs.steps[] | select(.id == "detect-project") | .run' "$ACTION_FILE" > "$BATS_TEST_TMPDIR/detect-project.sh"

  PROJECT_DIR="$BATS_TEST_TMPDIR/my-project"
  mkdir -p "$PROJECT_DIR"

  export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
  export BUILT_BRANCH_INPUT=""
  export PLUGIN_FILE=""
}

detect() {
  run bash -c "cd '$PROJECT_DIR' && bash -eo pipefail '$BATS_TEST_TMPDIR/detect-project.sh'"
}

output_value() {
  grep "^$1=" "$GITHUB_OUTPUT" | cut -d= -f2-
}

assert_detected() {
  detect
  [ "$status" -eq 0 ]
  [ "$(output_value type)" = "$1" ] || {
    echo "expected type '$1', got '$(output_value type)'" >&2
    return 1
  }
  [ "$(output_value built-branch)" = "$2" ] || {
    echo "expected built-branch '$2', got '$(output_value built-branch)'" >&2
    return 1
  }
}

plugin_header() {
  printf '<?php\n/**\n * Plugin Name: My Plugin\n * Version: 1.0.0\n */\n' > "$PROJECT_DIR/$1"
}

@test "detects a GitHub Action from action.yml" {
  touch "$PROJECT_DIR/action.yml"

  assert_detected github-action false
}

@test "detects a GitHub Action from action.yaml" {
  touch "$PROJECT_DIR/action.yaml"

  assert_detected github-action false
}

@test "prefers action.yml over composer.json" {
  touch "$PROJECT_DIR/action.yml"
  echo '{"type": "wordpress-plugin"}' > "$PROJECT_DIR/composer.json"

  assert_detected github-action false
}

@test "detects a WordPress plugin from its Composer type" {
  echo '{"type": "wordpress-plugin"}' > "$PROJECT_DIR/composer.json"

  assert_detected wordpress-plugin true
}

@test "detects a Composer library from its Composer type" {
  echo '{"type": "library"}' > "$PROJECT_DIR/composer.json"

  assert_detected composer-library false
}

@test "treats other Composer package types as libraries" {
  echo '{"type": "wp-cli-package"}' > "$PROJECT_DIR/composer.json"

  assert_detected composer-library false
}

@test "prefers an explicit library type over a plugin header" {
  echo '{"type": "library"}' > "$PROJECT_DIR/composer.json"
  plugin_header plugin.php

  assert_detected composer-library false
}

@test "detects a plugin from a header in <directory>.php when composer.json has no type" {
  echo '{"name": "alleyinteractive/my-project"}' > "$PROJECT_DIR/composer.json"
  plugin_header my-project.php

  assert_detected wordpress-plugin true
}

@test "detects a plugin from a header in plugin.php without composer.json" {
  plugin_header plugin.php

  assert_detected wordpress-plugin true
}

@test "detects a plugin from a header in the plugin-file input" {
  plugin_header main.php

  PLUGIN_FILE="main.php" assert_detected wordpress-plugin true
}

@test "treats composer.json without a type as a library" {
  echo '{"name": "alleyinteractive/my-project"}' > "$PROJECT_DIR/composer.json"

  assert_detected composer-library false
}

@test "does not treat a Composer project as a library" {
  echo '{"type": "project"}' > "$PROJECT_DIR/composer.json"

  assert_detected unknown true
}

@test "does not treat a WordPress theme as a library" {
  echo '{"type": "wordpress-theme"}' > "$PROJECT_DIR/composer.json"

  assert_detected unknown true
}

@test "falls back to unknown with a built branch" {
  echo '{"name": "my-project"}' > "$PROJECT_DIR/package.json"

  assert_detected unknown true
}

@test "the built-branch input turns off the built branch for a plugin" {
  echo '{"type": "wordpress-plugin"}' > "$PROJECT_DIR/composer.json"

  BUILT_BRANCH_INPUT="false" assert_detected wordpress-plugin false
}

@test "the built-branch input turns on the built branch for a library" {
  echo '{"type": "library"}' > "$PROJECT_DIR/composer.json"

  BUILT_BRANCH_INPUT="true" assert_detected composer-library true
}

@test "rejects an invalid built-branch input" {
  BUILT_BRANCH_INPUT="yes" detect

  [ "$status" -ne 0 ]
  [[ "$output" == *"built-branch input must be"* ]]
}

@test "prints the project type in a box" {
  echo '{"type": "library"}' > "$PROJECT_DIR/composer.json"
  detect

  [[ "${lines[0]}" == ┌* ]]
  [[ "${lines[1]}" == *"Project type:  composer-library"* ]]
  [[ "${lines[2]}" == *"Built branch:  false (inferred from the project type)"* ]]
  [[ "${lines[4]}" == └* ]]
}
