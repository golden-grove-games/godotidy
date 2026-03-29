# Godotidy

Editor addon for configurable GDScript style lint checks.

## Usage

1. Enable the plugin in `Project > Project Settings > Plugins`.
2. Open the editor and run `Project > Tools > Godotidy: Run Lint`.
3. Review output in the Godot output panel.

## CLI

Run Godotidy headlessly:

`godot --headless --path . -s res://addons/godotidy/scripts/cli/lint_cli.gd --`

Useful options:

- `--format=text|json`
- `--json`
- `--include=<res://dir>` (repeatable; overrides project-setting include paths)
- `--exclude=<res://dir>` (repeatable; overrides project-setting exclude paths)
- `--max-issues=<n>`
- `--output=<path>`

Exit codes:

- `0` clean or disabled
- `1` lint issues found
- `2` invalid arguments or output write failure

## Project settings

All settings live under `Project Settings > godotidy/*`.

- `godotidy/general/enabled`
- `godotidy/general/include_paths`
- `godotidy/general/exclude_paths`
- `godotidy/rules/godot_official/*`:
  - `max_line_length/enabled`
  - `max_line_length/value`
  - `indent_tabs_only`
  - `double_quotes`
  - `prefer_english_boolean_operators`
- `godotidy/rules/unofficial/*`:
  - `member_declaration_order`
  - `function_order`
  - `no_multiple_blank_lines`

## Current rules

- **Godot Official Rules** (enabled by default):
  - max line length
  - tabs-only indentation
  - prefer double quotes (single quotes allowed when they avoid escaping double quotes)
  - prefer `and`/`or`/`not` over `&&`/`||`/`!`
- **Unofficial Rules** (disabled by default):
  - member declaration order (`signal`, `const`, `enum`, `@export`, `@onready`, `var`)
  - function order (lifecycle callbacks, private `_` methods, public methods)
  - no multiple consecutive blank lines
