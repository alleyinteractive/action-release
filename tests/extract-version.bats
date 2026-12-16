#!/usr/bin/env bats

ACTION_FILE="$BATS_TEST_DIRNAME/../action.yml"

setup() {
  yq '.runs.steps[] | select(.id == "extract-version") | .run' "$ACTION_FILE" > "$BATS_TEST_TMPDIR/extract-version.sh"

  PROJECT_DIR="$BATS_TEST_TMPDIR/my-project"
  mkdir -p "$PROJECT_DIR"

  export GITHUB_OUTPUT="$BATS_TEST_TMPDIR/output"
  export PLUGIN_FILE=""
  export PROJECT_TYPE="composer-library"
}

extracted_version() {
  (cd "$PROJECT_DIR" && bash -eo pipefail "$BATS_TEST_TMPDIR/extract-version.sh" > /dev/null) &&
    grep '^value=' "$GITHUB_OUTPUT" | cut -d= -f2-
}

changelog() {
  printf '%s\n' "# Changelog" "" "$@" > "$PROJECT_DIR/CHANGELOG.md"
}

@test "reads the version from a changelog heading" {
  changelog "## 5.1.0" "" "- Changed" "" "## 5.0.0"

  [ "$(extracted_version)" = "5.1.0" ]
}

@test "skips the Unreleased heading" {
  changelog "## Unreleased" "" "Nothing yet." "" "## 5.1.0"

  [ "$(extracted_version)" = "5.1.0" ]
}

@test "reads a v-prefixed changelog heading" {
  changelog "## v1.24.1"

  [ "$(extracted_version)" = "1.24.1" ]
}

@test "reads a Keep a Changelog heading with brackets and a date" {
  changelog "## [Unreleased]" "" "## [2.0.0-beta.1] - 2026-01-01"

  [ "$(extracted_version)" = "2.0.0-beta.1" ]
}

@test "reads the changelog for a GitHub Action" {
  changelog "## 1.0.1"

  PROJECT_TYPE="github-action"
  [ "$(extracted_version)" = "1.0.1" ]
}

@test "prefers the package.json version over the changelog" {
  changelog "## 0.4.0"
  echo '{"version": "0.4.1"}' > "$PROJECT_DIR/package.json"

  [ "$(extracted_version)" = "0.4.1" ]
}

@test "does not read the changelog for a WordPress plugin" {
  changelog "## 1.2.0"

  PROJECT_TYPE="wordpress-plugin"
  [ "$(extracted_version)" = "false" ]
}

@test "does not read the changelog for an unknown project" {
  changelog "## 1.2.0"

  PROJECT_TYPE="unknown"
  [ "$(extracted_version)" = "false" ]
}

@test "finds no version when the changelog has no released heading" {
  changelog "## Unreleased"

  [ "$(extracted_version)" = "false" ]
}
