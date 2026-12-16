#!/usr/bin/env bash
set -eo pipefail

{
  echo "GITHUB_TOKEN=$([ -n "$INPUT_GITHUB_TOKEN" ] && echo "$INPUT_GITHUB_TOKEN" || echo "$DEFAULT_GITHUB_TOKEN")"
  echo "SKIP_BUILD=$([ "$INPUT_SKIP_BUILD" = "true" ] && echo "true" || echo "false")"
  echo "SKIP_COMPOSER_INSTALL=$([ "$INPUT_SKIP_COMPOSER_INSTALL" = "true" ] && echo "true" || echo "false")"
  echo "SKIP_NPM_INSTALL=$([ "$INPUT_SKIP_NPM_INSTALL" = "true" ] && echo "true" || echo "false")"
  echo "BUILT_BRANCH=${CURRENT_BRANCH}-built"
  echo "VERSION_TAG=$([ -n "$TAG_NAME" ] && echo "$TAG_NAME" || echo "false")"
} >> "$GITHUB_ENV"

# Read changelog contents from file to preserve special characters like backticks
if [[ "$INPUT_USE_CHANGELOG_NOTES" == "true" && "$CHANGELOG_EXTRACT_RESULT" == "success" ]]; then
  if [ -f /tmp/changelog_content.txt ]; then
    CHANGELOG_CONTENTS=$(cat /tmp/changelog_content.txt)

    if [[ -n "$CHANGELOG_CONTENTS" ]]; then
      echo "USE_CHANGELOG_NOTES=true" >> "$GITHUB_ENV"

      # Use a random heredoc delimiter so changelog content can never
      # contain the delimiter line and break out of the value.
      DELIMITER="CHANGELOG_EOF_$(openssl rand -hex 8 2>/dev/null || date +%s%N)"
      {
        echo "CHANGELOG_CONTENTS<<${DELIMITER}"
        echo "$CHANGELOG_CONTENTS"
        echo "${DELIMITER}"
      } >> "$GITHUB_ENV"
    else
      echo "USE_CHANGELOG_NOTES=false" >> "$GITHUB_ENV"
      echo "CHANGELOG_CONTENTS=" >> "$GITHUB_ENV"
    fi

    # Clean up temporary files
    rm -f /tmp/changelog_raw.json /tmp/changelog_content.txt
  else
    echo "USE_CHANGELOG_NOTES=false" >> "$GITHUB_ENV"
    echo "CHANGELOG_CONTENTS=" >> "$GITHUB_ENV"
  fi
else
  echo "USE_CHANGELOG_NOTES=false" >> "$GITHUB_ENV"
  echo "CHANGELOG_CONTENTS=" >> "$GITHUB_ENV"
fi
