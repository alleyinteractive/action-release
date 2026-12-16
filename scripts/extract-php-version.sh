#!/usr/bin/env bash
set -eo pipefail

if [[ -z "$PHP_VERSION" ]]; then
  PHP_VERSION="$DEFAULT_PHP_VERSION"

  if [ -f composer.json ]; then
    PHP_REQUIREMENT=$(cat composer.json | jq -r '.require.php // empty' 2>/dev/null || echo "")

    PHP_VERSION=${PHP_REQUIREMENT#^}
    PHP_VERSION=${PHP_VERSION#>=}
  else
    echo "No composer.json found, using input default: $PHP_VERSION"
  fi

  if [[ -z "$PHP_VERSION" ]]; then
    echo "Falling back to default PHP version: $DEFAULT_PHP_VERSION"
    PHP_VERSION="$DEFAULT_PHP_VERSION"
  else
    echo "Using inferred PHP version: $PHP_VERSION"
  fi
else
  echo "Using inputted PHP version: $PHP_VERSION"
fi

echo "value=$PHP_VERSION" >> "$GITHUB_OUTPUT"
