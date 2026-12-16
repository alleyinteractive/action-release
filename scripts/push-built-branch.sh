#!/usr/bin/env bash
set -eo pipefail

git config --global user.email "$GITHUB_ACTOR@users.noreply.github.com"
git config --global user.name "$GITHUB_ACTOR"

rm -rf docker_tag output.log

# Clear out the .gitignore file if .deployignore exists
if [[ -f "$GITHUB_WORKSPACE/.deployignore" ]]; then
  echo "Replacing .gitignore with .deployignore"
  mv .deployignore .gitignore
  git ls-files -i -c --exclude-standard . | xargs git rm --cached
elif [[ -f "$GITHUB_WORKSPACE/.distignore" ]]; then
  echo "Replacing .gitignore with .distignore"
  mv .distignore .gitignore
  git ls-files -i -c --exclude-standard . | xargs git rm --cached
fi

git checkout -b "$BUILT_BRANCH"

git add -A

if [[ $CREATING_RELEASE == "true" ]]; then
  git commit -m "Built changes for $VERSION_TAG from $CURRENT_BRANCH $GITHUB_SHA"
else
  git commit -m "Built changes from $CURRENT_BRANCH $GITHUB_SHA"
fi

git push --force -u origin "${BUILT_BRANCH}"
