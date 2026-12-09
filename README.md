# action-release

Create built releases of a project based on the WordPress plugin `Version`
header in your main plugin file and then falling back to the `version` property in
either `composer.json` or `package.json`. When the version is updated in either
file, the action will build the project, push a new tag up with the version, and
create a release. By default the release is created as a draft; set `draft` to
`'false'` to publish it immediately. A release whose version is lower than the
current latest release is not marked as the latest release.

The most common use of this workflow is for WordPress plugins or other packages
that require built assets (such as ones from Webpack or Gulp) to be included to
work but we don't want to include those assets in version control.

When the plugin's version is incremented on
`alleyinteractive/create-wordpress-plugin`-based plugins via `npm run release`,
the action will push a built version of the plugin to the `*-built` branch and
then create a release with the built assets. If the plugin's version was not
incremented, the action will still push the latest changes to the `*-built`
branch but will not create a release. This allows for a single workflow to
create a built version of a branch as well as a built release.

## Usage

Example usage in a workflow:

```yaml
name: Built Branch and Release

on:
  push:
    branches:
      - develop
      - main
      - production

permissions:
  contents: write

jobs:
  release:
    name: "Create Release"
    runs-on: ubuntu-latest
    steps:
      - uses: alleyinteractive/action-release@v1
```

If your plugin directory name doesn't match the main plugin file name, specify the `plugin-file` input:

```yaml
jobs:
  release:
    name: "Create Release"
    runs-on: ubuntu-latest
    steps:
      - uses: alleyinteractive/action-release@v1
        with:
          plugin-file: 'my-plugin.php'
```

## Inputs

> Specify using `with` keyword.

### `build-command`

- Specify the command to run for build.
- Accepts a string.
- Defaults to `'npm run build'`.

### `draft`

- Specify if the release should be drafted for a new release.
- Accepts a boolean string
- Defaults to `true`.

### `github-token`

- Specify the GitHub token to use.
- Accepts a string.
- Defaults to `${{ github.token }}`.

### `node-version`

- Specify the Node.js version to use.
- Accepts a string.
- Defaults to `''` and will use the latest LTS version if not specified.

### `php-version`

- Specify the PHP version to use.
- Accepts a string.
- Defaults to `''` and will infer from `composer.json` if available. If unable to infer, defaults to `8.2`.

### `skip-build`

- Specify if the build step should be skipped.
- Accepts a boolean string.
- Defaults to `'false'`.

### `skip-composer-install`

- Specify if the Composer install step should be skipped.
- Accepts a boolean string.
- Defaults to `'false'`.

### `skip-npm-install`

- Specify if the NPM install step (`npm ci`/`npm install`) should be skipped.
- Accepts a boolean string.
- Defaults to `'false'`.

### `release-notes`

- Specify the text to use as the release notes, in place of the changelog or GitHub's generated notes.
- Accepts a string, with these placeholders:
  - `{version}`: the version being released (`1.2.0`).
  - `{tag}`: the release's tag (`v1.2.0`).
  - `{changelog-anchor}`: the version without dots (`120`), matching the anchor GitHub gives a `## 1.2.0` heading.
  - `{changelog}`: the version's notes from `CHANGELOG.md`, or nothing if none are found. Requires `use-changelog-notes`.
- Defaults to `''` (empty), which uses `use-changelog-notes` and then GitHub's generated notes.

For example, to link to the changelog instead of copying it:

```yaml
- uses: alleyinteractive/action-release@develop
  with:
    release-notes: 'Please [see the changelog](https://github.com/${{ github.repository }}/blob/main/CHANGELOG.md#{changelog-anchor}) for details about this release.'
```

### `use-changelog-notes`
- Specify if the release notes should be generated from the changelog.
- Accepts a boolean string.
- Defaults to `'true'`.

### `plugin-file`

- Specify the main plugin file name to extract the version from.
- Accepts a string (e.g., `'my-plugin.php'`).
- Defaults to `''` (empty). When not specified, the action will look for `<directory-name>.php` first, then fall back to `plugin.php`.
- Useful when your plugin directory name doesn't match the main plugin file name.

## Changelog

Please see [CHANGELOG](CHANGELOG.md) for more information on what has changed
recently.

## Related Projects ❤️

- [alleyinteractive/action-test-php](https://github.com/alleyinteractive/action-test-php)

## Credits

This project is actively maintained by [Alley Interactive](https://github.com/alleyinteractive).

- [Sean Fisher](https://github.com/srtfisher)
- [All Contributors](../../contributors)

## License

The GNU General Public License (GPL) license. Please see [License File](LICENSE)
for more information.⏎
