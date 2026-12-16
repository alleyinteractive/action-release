#!/usr/bin/env bash
set -eo pipefail

if [ ! -f CHANGELOG.md ]; then
  echo "🚨 CHANGELOG.md file not found. Skipping changelog extraction."
  exit 0
fi

echo "Using changelog notes for version $PACKAGE_VERSION"
echo "Parsed changelog notes: (JSON length: ${#PARSE_CHANGELOG_RESULT} characters)"

# Save the raw JSON to a file. printf '%s' writes the value verbatim
# with no escape-sequence processing.
printf '%s' "$PARSE_CHANGELOG_RESULT" > /tmp/changelog_raw.json

CHANGELOG_CONTENTS=$(jq -r '.[0].contents // empty' /tmp/changelog_raw.json)
echo "Changelog contents: (content length: ${#CHANGELOG_CONTENTS} characters)"

if [[ -z "$CHANGELOG_CONTENTS" ]]; then
  echo "🚨 No changelog contents found. Exiting."
  exit 1
fi

# Save the extracted content to a file to preserve special characters
printf '%s\n' "$CHANGELOG_CONTENTS" > /tmp/changelog_content.txt

# Set a simple flag in GITHUB_OUTPUT
echo "value=success" >> "$GITHUB_OUTPUT"
