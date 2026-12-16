# Changelog

All notable changes to `action-release` will be documented in this file.

## 1.1.0

- Detect the project type (WordPress plugin, Composer library or GitHub Action) and print it in the logs.
- Release Composer libraries and GitHub Actions from the pushed commit, without installing, building or pushing a `*-built` branch.
- Read the version of a Composer library or GitHub Action from `CHANGELOG.md` when it has none in `composer.json` or `package.json`.
- Add the `built-branch` input to override the inferred release flow, and the `project-type` output.

## 1.0.1

- Add `release-notes` input to set the release notes from text, with `{version}`, `{tag}`, `{changelog-anchor}` and `{changelog}` placeholders.

## 1.0.0

- Create releases as drafts by default (`draft` now defaults to `true`).
- Don't mark a release as the latest when its version is lower than the current latest release.

## 0.8.0

- Fix issue with backticks being stripped from changelog notes due to GitHub Actions template processing.

## 0.7.0

- Add `plugin-file` input parameter to specify the main plugin file name for version extraction.

## 0.6.0

- Use the notes from the project's `CHANGELOG.md` for a release if found.

## 0.5.0

- Only delete files from Git if the `.deployignore`/`.distignore` file is present.

## 0.4.0

- Infer the PHP version from the `composer.json` file if not explicitly set.

## 0.3.0

- Revert the clearing out of `require`/`require-dev` from Composer.

## 0.2.0

- Prevent development dependencies from being installed during release.
- Clear out the `require` and `require-dev` sections of Composer during installation.

## 0.1.0

- Initial release.
