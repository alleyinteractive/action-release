#!/usr/bin/env bash
set -eo pipefail

echo "USE_CHANGELOG_NOTES: $USE_CHANGELOG_NOTES"
echo "PREVIOUS_TAG_VERSION: $PREVIOUS_TAG_VERSION"
echo "DRAFT_RELEASE: $DRAFT_RELEASE"

if [[ "$USE_BUILT_BRANCH" == "true" ]]; then
  RELEASE_TARGET="$BUILT_BRANCH"
else
  RELEASE_TARGET="$GITHUB_SHA"
fi

RELEASE_ARGS=("$VERSION_TAG" --target "$RELEASE_TARGET" -t "$VERSION_TAG")

if [[ "$DRAFT_RELEASE" == "true" ]]; then
  RELEASE_ARGS+=(-d)
fi

if ! LATEST_RELEASE_TAG=$(gh release view --json tagName -q .tagName 2>/tmp/latest-release-error.txt); then
  if grep -q "release not found" /tmp/latest-release-error.txt; then
    LATEST_RELEASE_TAG=""
  else
    cat /tmp/latest-release-error.txt >&2
    exit 1
  fi
fi
echo "LATEST_RELEASE_TAG: $LATEST_RELEASE_TAG"

NEW_VERSION="${VERSION_TAG#v}"
LATEST_VERSION="${LATEST_RELEASE_TAG#v}"

if [[ "$NEW_VERSION" == *-* ]]; then
  echo "$VERSION_TAG is a prerelease, not marking it as latest."
  RELEASE_ARGS+=(--latest=false)
elif [[ -n "$LATEST_VERSION" ]] && [[ "$(printf '%s\n%s\n' "$LATEST_VERSION" "$NEW_VERSION" | sort -V | tail -n 1)" != "$NEW_VERSION" ]]; then
  echo "$VERSION_TAG is lower than the latest release $LATEST_RELEASE_TAG, not marking it as latest."
  RELEASE_ARGS+=(--latest=false)
else
  RELEASE_ARGS+=(--latest)
fi

if [[ -n "$RELEASE_NOTES" ]]; then
  # Quoted replacements keep "&" in the values literal (bash 5.2 patsub_replacement).
  # {changelog} goes last so placeholders inside the changelog text are left alone.
  RELEASE_NOTES="${RELEASE_NOTES//"{version}"/"$PACKAGE_VERSION"}"
  RELEASE_NOTES="${RELEASE_NOTES//"{tag}"/"$VERSION_TAG"}"
  RELEASE_NOTES="${RELEASE_NOTES//"{changelog-anchor}"/"${PACKAGE_VERSION//./}"}"
  RELEASE_NOTES="${RELEASE_NOTES//"{changelog}"/"$CHANGELOG_CONTENTS"}"

  printf '%s\n' "$RELEASE_NOTES" > /tmp/release-notes.md
  cat /tmp/release-notes.md

  RELEASE_ARGS+=(-F /tmp/release-notes.md)
elif [[ "$USE_CHANGELOG_NOTES" == "true" ]] && [[ -n "$CHANGELOG_CONTENTS" ]]; then
  printf '%s\n' "$CHANGELOG_CONTENTS" > /tmp/release-notes.md
  cat /tmp/release-notes.md

  RELEASE_ARGS+=(-F /tmp/release-notes.md)
else
  RELEASE_ARGS+=(--generate-notes)

  if [[ -n "$PREVIOUS_TAG_VERSION" && "$PREVIOUS_TAG_VERSION" != "false" ]]; then
    RELEASE_ARGS+=(--notes-start-tag "$PREVIOUS_TAG_VERSION")
  fi
fi

gh release create "${RELEASE_ARGS[@]}"
