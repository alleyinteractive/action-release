#!/usr/bin/env bash
set -eo pipefail

has-plugin-header() {
  local file
  for file in "$PLUGIN_FILE" "$(basename "$(pwd)").php" plugin.php; do
    # WordPress only reads headers from the first 8 KB of the file.
    if [ -n "$file" ] && [ -f "$file" ] && grep -q "Plugin Name:" <(head -c 8192 "$file"); then
      return 0
    fi
  done
  return 1
}

COMPOSER_TYPE=""
if [ -f composer.json ]; then
  COMPOSER_TYPE=$(jq -r '.type // empty' composer.json 2>/dev/null || true)
fi

if [ -f action.yml ] || [ -f action.yaml ]; then
  PROJECT_TYPE="github-action"
elif [ "$COMPOSER_TYPE" = "wordpress-plugin" ]; then
  PROJECT_TYPE="wordpress-plugin"
elif [ -n "$COMPOSER_TYPE" ] && [ "$COMPOSER_TYPE" != "project" ] && [[ "$COMPOSER_TYPE" != wordpress-* ]]; then
  PROJECT_TYPE="composer-library"
elif has-plugin-header; then
  PROJECT_TYPE="wordpress-plugin"
elif [ -f composer.json ] && [ -z "$COMPOSER_TYPE" ]; then
  PROJECT_TYPE="composer-library"
else
  PROJECT_TYPE="unknown"
fi

case "$BUILT_BRANCH_INPUT" in
  true|false)
    BUILT_BRANCH="$BUILT_BRANCH_INPUT"
    BUILT_BRANCH_SOURCE="set by the built-branch input"
    ;;
  "")
    case "$PROJECT_TYPE" in
      github-action|composer-library) BUILT_BRANCH="false" ;;
      *) BUILT_BRANCH="true" ;;
    esac
    BUILT_BRANCH_SOURCE="inferred from the project type"
    ;;
  *)
    echo "::error::The built-branch input must be 'true', 'false' or empty, got '$BUILT_BRANCH_INPUT'."
    exit 1
    ;;
esac

if [ "$BUILT_BRANCH" = "true" ]; then
  RELEASE_FLOW="build, push to a -built branch and release from it"
else
  RELEASE_FLOW="release the pushed commit as is"
fi

LINES=(
  "Project type:  $PROJECT_TYPE"
  "Built branch:  $BUILT_BRANCH ($BUILT_BRANCH_SOURCE)"
  "Release flow:  $RELEASE_FLOW"
)

WIDTH=0
for LINE in "${LINES[@]}"; do
  if (( ${#LINE} > WIDTH )); then
    WIDTH=${#LINE}
  fi
done
BORDER=$(printf '─%.0s' $(seq 1 $((WIDTH + 2))))

echo "┌${BORDER}┐"
for LINE in "${LINES[@]}"; do
  printf '│ %-*s │\n' "$WIDTH" "$LINE"
done
echo "└${BORDER}┘"

echo "type=$PROJECT_TYPE" >> "$GITHUB_OUTPUT"
echo "built-branch=$BUILT_BRANCH" >> "$GITHUB_OUTPUT"
