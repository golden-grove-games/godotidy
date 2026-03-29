# Godotidy

Configurable linting addon for GDScript in Godot 4.

Godotidy ships as an editor plugin and a headless CLI, so it can be used locally and in CI.

## Requirements

- Godot `4.6+` (tested with `4.6.1`)

## Install

Copy `addons/godotidy` into your project:

```
your_project/
  addons/
    godotidy/
      plugin.cfg
      scripts/
```

Then enable it in `Project > Project Settings > Plugins`.

## Run in editor

- `Project > Tools > Godotidy: Run Lint`

Output appears in the Godot output panel.

## Run in CLI

```bash
godot --headless --path . -s res://addons/godotidy/scripts/cli/lint_cli.gd --
```

Useful options:

- `--format=text|json`
- `--json` (shortcut for JSON output)
- `--include=<res://dir>` (repeatable)
- `--exclude=<res://dir>` (repeatable)
- `--max-issues=<n>`
- `--output=<path>`

Exit codes:

- `0` clean or disabled
- `1` lint issues found
- `2` invalid args or output write failure

## Configuration

Settings live under `Project Settings > godotidy/*`:

- `general/*`: enable/disable and include/exclude paths
- `rules/godot_official/*`: official style checks
- `rules/unofficial/*`: optional extra checks

See [addon README](addons/godotidy/README.md) for full rule details.

## CI example (GitHub Actions)

```yaml
- name: Run Godotidy
  run: >
    godot --headless
    --path "${{ github.workspace }}"
    -s res://addons/godotidy/scripts/cli/lint_cli.gd
    --
    --include=res://scripts
    --include=res://scenes
    --include=res://tests
    --exclude=res://addons
    --exclude=res://.godot
```

## License

MIT. See [LICENSE](LICENSE).
