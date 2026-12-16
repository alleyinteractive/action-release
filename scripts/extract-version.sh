#!/usr/bin/env bash
set -eo pipefail

PACKAGE_VERSION=""
PLUGIN_NAME=$(basename "$(pwd)")

echo "Using Plugin Name: $PLUGIN_NAME"

extract-version() {
  grep -E "Version:\s*[0-9]+\.[0-9]+\.[0-9]+" "$1" | grep -Eo "[0-9]+\.[0-9]+\.[0-9]+" | head -1
}

if [ -n "$PLUGIN_FILE" ] && [ -f "$PLUGIN_FILE" ]; then
  echo "Using specified plugin file: $PLUGIN_FILE"
  PACKAGE_VERSION=$(extract-version "$PLUGIN_FILE")
elif [ -f "$PLUGIN_NAME.php" ]; then
  PACKAGE_VERSION=$(extract-version "$PLUGIN_NAME.php")
elif [ -f "plugin.php" ]; then
  PACKAGE_VERSION=$(extract-version "plugin.php")
fi

if [ -f composer.json ] && [ -z "$PACKAGE_VERSION" ]; then
  PACKAGE_VERSION=$(cat composer.json | jq -r '.version')

  if [ "$PACKAGE_VERSION" = "null" ]; then
    PACKAGE_VERSION=""
  fi
fi

if [ -f package.json ] && [ -z "$PACKAGE_VERSION" ]; then
  PACKAGE_VERSION=$(cat package.json | jq -r '.version')

  if [ "$PACKAGE_VERSION" = "null" ]; then
    PACKAGE_VERSION=""
  fi
fi

# Plugins are left out so one whose version is 0.0.0 doesn't start releasing from its changelog.
if [ -f CHANGELOG.md ] && [ -z "$PACKAGE_VERSION" ] && [[ "$PROJECT_TYPE" == "github-action" || "$PROJECT_TYPE" == "composer-library" ]]; then
  CHANGELOG_HEADING=$(grep -m 1 -E '^##[[:space:]]+\[?v?[0-9]+\.[0-9]+\.[0-9]+' CHANGELOG.md || true)
  PACKAGE_VERSION=$(echo "$CHANGELOG_HEADING" | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+[^][:space:]]*' | head -1 || true)

  if [ -n "$PACKAGE_VERSION" ]; then
    echo "Using version from CHANGELOG.md: $PACKAGE_VERSION"
  fi
fi

# Validate that we have a semver version number
if [ -n "$PACKAGE_VERSION" ]; then
  if ! [[ "$PACKAGE_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]]; then
    echo "Invalid version number: $PACKAGE_VERSION"
    exit 1
  fi
fi

# Ignore the version if it's 0.0.0
if [ "$PACKAGE_VERSION" = "0.0.0" ]; then
  PACKAGE_VERSION=""
fi

echo "Package Version: $PACKAGE_VERSION"

if [ -z "$PACKAGE_VERSION" ]; then
  echo "value=false" >> "$GITHUB_OUTPUT"
else
  echo "value=$PACKAGE_VERSION" >> "$GITHUB_OUTPUT"
fi
