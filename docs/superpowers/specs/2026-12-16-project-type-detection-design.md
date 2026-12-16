# Project type detection

## Intent

`action-release` only works for WordPress plugins today. We want to run it, with no configuration, on Alley's Composer libraries (wp-type-extensions, wp-match-blocks, wordpress-autoloader, …) and on its GitHub Action repos (action-changelog-extractor, action-test-php, this repo, …). Those are released by hand now. A survey of the 130 public Alley repos found the 33 current users are all WordPress plugins, 30 Composer libraries and 12 actions are released by hand, and most of those carry their version only in `CHANGELOG.md`.

## Goals

- Detect the project type and pick the release flow from it.
- **Built** flow (unchanged): install, build, push `<branch>-built`, release from the built branch.
- **Source** flow: no install, no build, no built branch; release tags the pushed commit (`$GITHUB_SHA`).
- New `built-branch` input that overrides the inferred flow.
- Source projects can take their version from the newest released heading in `CHANGELOG.md`.

## Non-goals

- Publishing to npm or Packagist.
- mantle-framework (`*.x` monorepo branches) and alley-scripts.
- Updating floating major tags (`v1`). Action repos keep using `alleyinteractive/action-update-major-tag` on `release: published`.
- Detecting themes or plain npm packages. Nothing in scope needs them; they fall to `unknown`.

## Anti-goals

- Any change in behavior for an existing plugin user. A plugin wrongly detected as a source project would silently stop getting its built branch.
- Plugins whose version is `0.0.0` starting to release because a changelog was found.

## Approaches

- **A. One detection step in `action.yml` (chosen).** A `detect-project` step outputs the type and the resolved flow; existing steps gain `if:` checks. Matches the action's current inline-bash shape and is tested the same way `create-release` is (yq extracts the step by `id`, bats runs it).
- B. Move logic into `scripts/*.sh`. Cleaner to test in isolation, but splits the action into two styles and rewrites working steps.
- C. A separate action for source releases. Needs per-repo choice, which is the configuration we're avoiding, and two flows to maintain.

## Design

### Detection (`detect-project` step, first after checkout)

First match wins:

1. `action.yml` or `action.yaml` at the root → `github-action`.
2. `composer.json` with `type: wordpress-plugin` → `wordpress-plugin`.
3. `composer.json` with any other non-empty `type` except `project` and other `wordpress-*` types (`library`, `wp-cli-package`, `composer-plugin`, `phpcodesniffer-standard`, …) → `composer-library`. An explicit type beats a stray PHP file (wp-concurrent-remote-requests is a library with a `plugin.php`).
4. A `Plugin Name:` header in the `plugin-file` input, `<dir>.php` or `plugin.php` → `wordpress-plugin`. Catches old plugins whose `composer.json` has no type, or that have no `composer.json`.
5. `composer.json` with no `type` (Composer's default is `library`) → `composer-library`.
6. Otherwise → `unknown`.

Flow: `wordpress-plugin` and `unknown` are built; `github-action` and `composer-library` are source. A non-empty `built-branch` input (`'true'`/`'false'`) overrides this.

Outputs: `type` and `built-branch` (`true`/`false`). The action exposes `type` as a new action output, `project-type`.

The step prints the type, the flow and whether it was inferred or set by the input in a box in the logs, so it's easy to spot.

### Version

The existing chain (plugin header → `composer.json` `version` → `package.json` `version`) is unchanged. When it finds nothing and the type is `github-action` or `composer-library`, read the first `## ` heading in `CHANGELOG.md` that is a version, accepting `## 1.2.0`, `## v1.2.0` and `## [1.2.0] - 2026-01-01`. `## Unreleased` is skipped. The fallback is tied to type, not to `built-branch`, so plugins are never affected.

### Steps gated on the flow

When `built-branch` resolves to `false`:

- Composer Install: skipped.
- NPM Install and Build: skipped.
- Push to `-built` branch: skipped.
- Create release: `--target "$GITHUB_SHA"` instead of `--target "$BUILT_BRANCH"`.

Everything else (tag-exists check, changelog notes, draft default, latest handling, `release-notes`) is shared.

### Inputs, outputs, docs

- `built-branch` input, default `''` (infer).
- `project-type` output.
- README: describe detection, the two flows, the new input and output, and a library/action example.
- CHANGELOG: new `1.1.0` entry.

### Tests

- New `tests/detect-project.bats`: a fixture directory per rule above, including the precedence cases (action + composer, library type + plugin.php, untyped composer + plugin header) and the override.
- Version step: extract and test the changelog fallback (plain, `v`-prefixed, bracketed, `Unreleased` first, plugin type ignores the changelog).
- `create-release.bats`: target is the SHA in the source flow and the built branch otherwise.

## Left to the builder

- Exact env var names and how the release step learns the target.
- Whether the version step is restructured or just extended, as long as plugin behavior is unchanged.
