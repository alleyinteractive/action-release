#!/usr/bin/env bash
set -eo pipefail

if [ -z "$NODE_VERSION" ]; then
  NODE_VERSION="$DEFAULT_NODE_VERSION"

  if [ -f package.json ]; then
    NODE_VERSION=$(cat package.json | jq -r '.engines.node // empty' 2>/dev/null || echo "")

    if [[ -z "$NODE_VERSION" ]]; then
      echo "Unable to find node version, falling back to default version: $DEFAULT_NODE_VERSION"
      NODE_VERSION="$DEFAULT_NODE_VERSION"
    else
      echo "Using Node version from package.json: $NODE_VERSION"
    fi
  fi
else
  echo "Using inputted Node version: $NODE_VERSION"
fi

echo "value=$NODE_VERSION" >> "$GITHUB_OUTPUT"
