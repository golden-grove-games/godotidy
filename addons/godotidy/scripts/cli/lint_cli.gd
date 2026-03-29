extends SceneTree

const FORMAT_TEXT := "text"
const FORMAT_JSON := "json"

func _init() -> void:
	GodotidyLintEngine.register_project_settings()

	var options: CliOptions = _default_options()
	var parse_result: ParseResult = _parse_options(OS.get_cmdline_user_args(), options)

	if parse_result.show_help:
		_print_usage()
		quit()
		return

	if parse_result.error_message != "":
		push_error(parse_result.error_message)
		_print_usage()
		quit(2)
		return

	var config := GodotidyLintEngine.load_config_from_project_settings()
	config["include_paths"] = PackedStringArray(options.include_paths)
	config["exclude_paths"] = PackedStringArray(options.exclude_paths)
	var report := GodotidyLintEngine.run_project_lint_with_config(config)
	var output := _format_output(report, options)

	print(output)

	if options.output_path != "":
		var write_result := _write_output(options.output_path, output)
		if write_result != OK:
			push_error("Failed writing Godotidy report to %s (error %d)" % [options.output_path, write_result])
			quit(2)
			return

		print("Saved Godotidy report: %s" % options.output_path)

	if bool(report.get("disabled", false)):
		quit()
		return

	var issue_count := int(report.get("issue_count", 0))
	quit(1 if issue_count > 0 else 0)

func _default_options() -> CliOptions:
	var options := CliOptions.new()
	var config := GodotidyLintEngine.load_config_from_project_settings()
	for include_path in PackedStringArray(config["include_paths"]):
		options.include_paths.append(String(include_path))

	for exclude_path in PackedStringArray(config["exclude_paths"]):
		options.exclude_paths.append(String(exclude_path))

	return options

func _parse_options(args: Array[String], options: CliOptions) -> ParseResult:
	var result := ParseResult.new()

	for arg in args:
		if arg == "--help" || arg == "-h":
			result.show_help = true
			return result

		if arg == "--json":
			options.format = FORMAT_JSON
			continue

		if arg.begins_with("--format="):
			options.format = arg.trim_prefix("--format=")
			continue

		if arg.begins_with("--output="):
			options.output_path = arg.trim_prefix("--output=")
			continue

		if arg.begins_with("--max-issues="):
			options.max_issues = arg.trim_prefix("--max-issues=").to_int()
			continue

		if arg.begins_with("--include="):
			if !options.include_paths_overridden:
				options.include_paths.clear()
				options.include_paths_overridden = true

			options.include_paths.append(arg.trim_prefix("--include="))
			continue

		if arg.begins_with("--exclude="):
			if !options.exclude_paths_overridden:
				options.exclude_paths.clear()
				options.exclude_paths_overridden = true

			options.exclude_paths.append(arg.trim_prefix("--exclude="))
			continue

		result.error_message = "Unknown argument: %s" % arg
		return result

	if options.format != FORMAT_TEXT && options.format != FORMAT_JSON:
		result.error_message = "Invalid --format value: %s" % options.format
		return result

	if options.max_issues <= 0:
		result.error_message = "--max-issues must be > 0"
		return result

	if options.include_paths.is_empty():
		result.error_message = "At least one include path is required"
		return result

	for include_path in options.include_paths:
		if !_is_res_path(include_path):
			result.error_message = "--include must be a res:// path"
			return result

	for exclude_path in options.exclude_paths:
		if !_is_res_path(exclude_path):
			result.error_message = "--exclude must be a res:// path"
			return result

	return result

func _format_output(report: Dictionary, options: CliOptions) -> String:
	if options.format == FORMAT_JSON:
		return GodotidyLintEngine.report_to_json(report)

	return "\n".join(GodotidyLintEngine.report_to_lines(report, options.max_issues))

func _write_output(path: String, content: String) -> int:
	var absolute_path := _resolve_write_path(path)
	var directory_path := absolute_path.get_base_dir()

	if directory_path != "":
		var ensure_result := DirAccess.make_dir_recursive_absolute(directory_path)
		if ensure_result != OK:
			return ensure_result

	var output_file := FileAccess.open(absolute_path, FileAccess.WRITE)
	if output_file == null:
		return FileAccess.get_open_error()

	output_file.store_string(content)
	output_file.flush()
	output_file.close()
	return OK

func _resolve_write_path(path: String) -> String:
	if path.begins_with("res://") || path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)

	return path

func _is_res_path(path: String) -> bool:
	return path.begins_with("res://")

func _print_usage() -> void:
	var usage_lines: Array[String] = [
		"Godotidy CLI",
		"Usage:",
		"  godot --headless --path . -s res://addons/godotidy/scripts/cli/lint_cli.gd -- [options]",
		"",
		"Options:",
		"  --json                   Shortcut for --format=json",
		"  --format=text|json       Output format (default: text)",
		"  --include=<res://dir>    Override include paths from project settings (repeatable)",
		"  --exclude=<res://dir>    Override exclude paths from project settings (repeatable)",
		"  --max-issues=<n>         Max issue lines shown in text output (default: 250)",
		"  --output=<path>          Write report to file (abs, res://, or user://)",
		"  --help                   Show this message",
		"",
		"Exit codes:",
		"  0 clean or disabled",
		"  1 lint issues found",
		"  2 invalid arguments or output write failure",
	]

	print("\n".join(PackedStringArray(usage_lines)))

class CliOptions:
	var format: String = FORMAT_TEXT
	var include_paths: Array[String] = []
	var exclude_paths: Array[String] = []
	var output_path: String = ""
	var max_issues: int = GodotidyLintEngine.DEFAULT_REPORT_ISSUE_LIMIT
	var include_paths_overridden: bool = false
	var exclude_paths_overridden: bool = false

class ParseResult:
	var show_help: bool = false
	var error_message: String = ""
