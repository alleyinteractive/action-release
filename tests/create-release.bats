#!/usr/bin/env bats

ACTION_FILE="$BATS_TEST_DIRNAME/../action.yml"

setup() {
  yq '.runs.steps[] | select(.id == "create-release") | .run' "$ACTION_FILE" > "$BATS_TEST_TMPDIR/create-release.sh"

  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/gh" <<'EOF'
#!/usr/bin/env bash
if [[ "$1 $2" == "release view" ]]; then
  if [[ -z "$FAKE_LATEST_TAG" ]]; then
    echo "release not found" >&2
    exit 1
  fi
  echo "$FAKE_LATEST_TAG"
elif [[ "$1 $2" == "release create" ]]; then
  shift 2
  printf '%s\n' "$@" > "$GH_ARGS_FILE"
  while [[ $# -gt 0 ]]; do
    if [[ "$1" == "-F" ]]; then
      cp "$2" "$GH_NOTES_FILE"
    fi
    shift
  done
fi
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/gh"

  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  export GH_ARGS_FILE="$BATS_TEST_TMPDIR/gh-args"
  export GH_NOTES_FILE="$BATS_TEST_TMPDIR/gh-notes"

  export VERSION_TAG="v1.2.0"
  export PACKAGE_VERSION="1.2.0"
  export BUILT_BRANCH="main-built"
  export USE_BUILT_BRANCH="true"
  export GITHUB_SHA="abc123"
  export DRAFT_RELEASE="true"
  export PREVIOUS_TAG_VERSION="false"
  export USE_CHANGELOG_NOTES="false"
  export CHANGELOG_CONTENTS=""
  export RELEASE_NOTES=""
  export FAKE_LATEST_TAG=""
}

create_release() {
  run bash "$BATS_TEST_TMPDIR/create-release.sh"
  [ "$status" -eq 0 ]
}

assert_arg() {
  grep -qxF -- "$1" "$GH_ARGS_FILE" || {
    echo "expected argument '$1' in:" >&2
    cat "$GH_ARGS_FILE" >&2
    return 1
  }
}

refute_arg() {
  ! grep -qxF -- "$1" "$GH_ARGS_FILE" || {
    echo "unexpected argument '$1' in:" >&2
    cat "$GH_ARGS_FILE" >&2
    return 1
  }
}

assert_arg_pair() {
  grep -A1 -xF -- "$1" "$GH_ARGS_FILE" | tail -n 1 | grep -qxF -- "$2" || {
    echo "expected '$1 $2' in:" >&2
    cat "$GH_ARGS_FILE" >&2
    return 1
  }
}

@test "the draft input defaults to true" {
  [ "$(yq '.inputs.draft.default' "$ACTION_FILE")" = "true" ]
}

@test "creates the release for the tag on the built branch" {
  create_release

  [ "$(head -n 1 "$GH_ARGS_FILE")" = "v1.2.0" ]
  assert_arg_pair --target main-built
  assert_arg_pair -t v1.2.0
}

@test "creates the release for the tag on the pushed commit without a built branch" {
  USE_BUILT_BRANCH="false" create_release

  assert_arg_pair --target abc123
  refute_arg main-built
}

@test "creates a draft release when draft is true" {
  create_release

  assert_arg -d
}

@test "publishes the release when draft is false" {
  DRAFT_RELEASE="false" create_release

  refute_arg -d
}

@test "marks the release as latest when there is no existing release" {
  create_release

  assert_arg --latest
  refute_arg --latest=false
}

@test "marks the release as latest when it is higher than the latest release" {
  FAKE_LATEST_TAG="v1.1.0" create_release

  assert_arg --latest
}

@test "compares versions numerically rather than as text" {
  FAKE_LATEST_TAG="v1.9.0" VERSION_TAG="v1.10.0" create_release

  assert_arg --latest
}

@test "does not mark the release as latest when it is lower than the latest release" {
  FAKE_LATEST_TAG="v2.0.0" create_release

  assert_arg --latest=false
  refute_arg --latest
}

@test "generates notes from the start of history when there is no previous tag" {
  create_release

  assert_arg --generate-notes
  refute_arg --notes-start-tag
}

@test "generates notes since the previous tag" {
  PREVIOUS_TAG_VERSION="v1.1.0" create_release

  assert_arg --generate-notes
  assert_arg_pair --notes-start-tag v1.1.0
}

@test "uses the changelog notes when they are available" {
  USE_CHANGELOG_NOTES="true" CHANGELOG_CONTENTS=$'### Fixed\n\n- Keep `backticks` intact' create_release

  refute_arg --generate-notes
  [ "$(cat "$GH_NOTES_FILE")" = $'### Fixed\n\n- Keep `backticks` intact' ]
}

@test "falls back to generated notes when the changelog has no notes" {
  USE_CHANGELOG_NOTES="true" create_release

  assert_arg --generate-notes
}

@test "replaces the release-notes placeholders" {
  RELEASE_NOTES='See https://example.com/CHANGELOG.md#{changelog-anchor} for {tag} ({version}).' create_release

  refute_arg --generate-notes
  [ "$(cat "$GH_NOTES_FILE")" = "See https://example.com/CHANGELOG.md#120 for v1.2.0 (1.2.0)." ]
}

@test "uses release-notes instead of the changelog notes" {
  USE_CHANGELOG_NOTES="true" CHANGELOG_CONTENTS="- From the changelog" RELEASE_NOTES="Custom notes" create_release

  [ "$(cat "$GH_NOTES_FILE")" = "Custom notes" ]
}

@test "inserts the changelog notes into release-notes verbatim" {
  USE_CHANGELOG_NOTES="true" \
    CHANGELOG_CONTENTS='- Fix A & B, and leave `{tag}` alone' \
    RELEASE_NOTES=$'Release {version}\n\n{changelog}' \
    create_release

  [ "$(cat "$GH_NOTES_FILE")" = $'Release 1.2.0\n\n- Fix A & B, and leave `{tag}` alone' ]
}

@test "replaces {changelog} with nothing when there are no changelog notes" {
  RELEASE_NOTES='Release {version}{changelog}' create_release

  [ "$(cat "$GH_NOTES_FILE")" = "Release 1.2.0" ]
}
