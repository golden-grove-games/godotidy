@tool
class_name GodotidyLintEngine
extends RefCounted

const RULE_MAX_LINE_LENGTH := "max_line_length"
const RULE_INDENT_TABS := "indent_tabs"
const RULE_DOUBLE_QUOTES := "double_quotes"
const RULE_BOOLEAN_OPERATORS := "boolean_operators"
const RULE_UNOFFICIAL_MEMBER_ORDER := "unofficial_member_order"
const RULE_UNOFFICIAL_FUNCTION_ORDER := "unofficial_function_order"
const RULE_UNOFFICIAL_MULTIPLE_BLANK_LINES := "unofficial_multiple_blank_lines"
const RULE_IO := "io"
const DEFAULT_REPORT_ISSUE_LIMIT := 250

const SETTING_ENABLED := "godotidy/general/enabled"
const SETTING_INCLUDE_PATHS := "godotidy/general/include_paths"
const SETTING_EXCLUDE_PATHS := "godotidy/general/exclude_paths"
const OFFICIAL_RULES_GROUP_PATH := "godotidy/rules/godot_official"
const SETTING_MAX_LINE_LENGTH_ENABLED := "%s/max_line_length/enabled" % OFFICIAL_RULES_GROUP_PATH
const SETTING_MAX_LINE_LENGTH_VALUE := "%s/max_line_length/value" % OFFICIAL_RULES_GROUP_PATH
const SETTING_INDENT_TABS := "%s/indent_tabs_only" % OFFICIAL_RULES_GROUP_PATH
const SETTING_DOUBLE_QUOTES := "%s/double_quotes" % OFFICIAL_RULES_GROUP_PATH
const SETTING_PREFER_ENGLISH_BOOLEAN_OPERATORS := "%s/prefer_english_boolean_operators" % OFFICIAL_RULES_GROUP_PATH
const UNOFFICIAL_RULES_GROUP_PATH := "godotidy/rules/unofficial"
const SETTING_UNOFFICIAL_MEMBER_ORDER := "%s/member_declaration_order" % UNOFFICIAL_RULES_GROUP_PATH
const SETTING_UNOFFICIAL_FUNCTION_ORDER := "%s/function_order" % UNOFFICIAL_RULES_GROUP_PATH
const SETTING_UNOFFICIAL_EXTRA_LIFECYCLE_FUNCTIONS := "%s/extra_lifecycle_functions" % UNOFFICIAL_RULES_GROUP_PATH
const SETTING_UNOFFICIAL_NO_MULTIPLE_BLANK_LINES := "%s/no_multiple_blank_lines" % UNOFFICIAL_RULES_GROUP_PATH

const DEFAULT_INCLUDE_PATHS := [
	"res://",
]
const DEFAULT_EXCLUDE_PATHS := [
	"res://addons",
	"res://.godot",
]
const LIFECYCLE_FUNCTION_NAMES := [
	"_init",
	"_enter_tree",
	"_ready",
	"_process",
	"_physics_process",
	"_input",
	"_unhandled_input",
	"_unhandled_key_input",
	"_shortcut_input",
	"_gui_input",
	"_draw",
	"_exit_tree",
	"_notification",
]

static func register_project_settings() -> void:
	var changed := false
	changed = _ensure_default_setting(SETTING_ENABLED, true) || changed
	changed = _ensure_default_setting(SETTING_INCLUDE_PATHS, PackedStringArray(DEFAULT_INCLUDE_PATHS)) || changed
	changed = _ensure_default_setting(SETTING_EXCLUDE_PATHS, PackedStringArray(DEFAULT_EXCLUDE_PATHS)) || changed
	changed = _ensure_default_setting(SETTING_MAX_LINE_LENGTH_ENABLED, true) || changed
	changed = _ensure_default_setting(SETTING_MAX_LINE_LENGTH_VALUE, 100) || changed
	changed = _ensure_default_setting(SETTING_INDENT_TABS, true) || changed
	changed = _ensure_default_setting(SETTING_DOUBLE_QUOTES, true) || changed
	changed = _ensure_default_setting(SETTING_PREFER_ENGLISH_BOOLEAN_OPERATORS, true) || changed
	changed = _ensure_default_setting(SETTING_UNOFFICIAL_MEMBER_ORDER, false) || changed
	changed = _ensure_default_setting(SETTING_UNOFFICIAL_FUNCTION_ORDER, false) || changed
	changed = _ensure_default_setting(SETTING_UNOFFICIAL_EXTRA_LIFECYCLE_FUNCTIONS, PackedStringArray()) || changed
	changed = _ensure_default_setting(SETTING_UNOFFICIAL_NO_MULTIPLE_BLANK_LINES, false) || changed

	_register_project_setting_infos()

	if changed:
		ProjectSettings.save()

static func default_config() -> Dictionary:
	return {
		"enabled": true,
		"include_paths": PackedStringArray(DEFAULT_INCLUDE_PATHS),
		"exclude_paths": PackedStringArray(DEFAULT_EXCLUDE_PATHS),
		"max_line_length_enabled": true,
		"max_line_length": 100,
		"indent_tabs_only": true,
		"double_quotes": true,
		"prefer_english_boolean_operators": true,
		"unofficial_member_declaration_order": false,
		"unofficial_function_order": false,
		"unofficial_extra_lifecycle_functions": PackedStringArray(),
		"unofficial_no_multiple_blank_lines": false,
	}

static func load_config_from_project_settings() -> Dictionary:
	var config := default_config()
	config["enabled"] = bool(ProjectSettings.get_setting(SETTING_ENABLED, config["enabled"]))
	config["include_paths"] = _to_packed_string_array(ProjectSettings.get_setting(SETTING_INCLUDE_PATHS, config["include_paths"]))
	config["exclude_paths"] = _to_packed_string_array(ProjectSettings.get_setting(SETTING_EXCLUDE_PATHS, config["exclude_paths"]))
	config["max_line_length_enabled"] = bool(ProjectSettings.get_setting(SETTING_MAX_LINE_LENGTH_ENABLED, config["max_line_length_enabled"]))
	config["max_line_length"] = int(ProjectSettings.get_setting(SETTING_MAX_LINE_LENGTH_VALUE, config["max_line_length"]))
	config["indent_tabs_only"] = bool(ProjectSettings.get_setting(SETTING_INDENT_TABS, config["indent_tabs_only"]))
	config["double_quotes"] = bool(ProjectSettings.get_setting(SETTING_DOUBLE_QUOTES, config["double_quotes"]))
	config["prefer_english_boolean_operators"] = bool(ProjectSettings.get_setting(
		SETTING_PREFER_ENGLISH_BOOLEAN_OPERATORS,
		config["prefer_english_boolean_operators"]
	))
	config["unofficial_member_declaration_order"] = bool(ProjectSettings.get_setting(
		SETTING_UNOFFICIAL_MEMBER_ORDER,
		config["unofficial_member_declaration_order"]
	))
	config["unofficial_function_order"] = bool(ProjectSettings.get_setting(
		SETTING_UNOFFICIAL_FUNCTION_ORDER,
		config["unofficial_function_order"]
	))
	config["unofficial_extra_lifecycle_functions"] = _to_packed_string_array(ProjectSettings.get_setting(
		SETTING_UNOFFICIAL_EXTRA_LIFECYCLE_FUNCTIONS,
		config["unofficial_extra_lifecycle_functions"]
	))
	config["unofficial_no_multiple_blank_lines"] = bool(ProjectSettings.get_setting(
		SETTING_UNOFFICIAL_NO_MULTIPLE_BLANK_LINES,
		config["unofficial_no_multiple_blank_lines"]
	))
	return config

static func run_project_lint() -> Dictionary:
	var config := load_config_from_project_settings()
	return run_project_lint_with_config(config)

static func run_project_lint_with_config(config: Dictionary) -> Dictionary:
	if not bool(config["enabled"]):
		return {
			"disabled": true,
			"file_count": 0,
			"issue_count": 0,
			"issues": [],
		}

	var file_paths := _collect_gd_files(config["include_paths"], config["exclude_paths"])
	file_paths.sort()

	var issues: Array[Dictionary] = []
	for file_path in file_paths:
		var file := FileAccess.open(file_path, FileAccess.READ)
		if file == null:
			issues.append(_make_issue(file_path, 1, RULE_IO, "Unable to read file"))
			continue

		var source := file.get_as_text()
		issues.append_array(lint_source(source, file_path, config))

	return {
		"disabled": false,
		"file_count": file_paths.size(),
		"issue_count": issues.size(),
		"issues": issues,
	}

static func report_to_lines(report: Dictionary, issue_limit: int = DEFAULT_REPORT_ISSUE_LIMIT) -> PackedStringArray:
	var lines := PackedStringArray()

	if bool(report.get("disabled", false)):
		lines.append("Linting is disabled (`godotidy/general/enabled`).")
		return lines

	var issue_count := int(report.get("issue_count", 0))
	var file_count := int(report.get("file_count", 0))

	if issue_count == 0:
		lines.append("No issues found across %d files." % file_count)
		return lines

	lines.append("Found %d issues across %d files." % [issue_count, file_count])

	var issues: Array = report.get("issues", [])
	var printed_count := 0

	for issue_variant in issues:
		var issue: Dictionary = issue_variant
		lines.append("%s:%d [%s] %s" % [
			String(issue.get("file_path", "res://unknown")),
			int(issue.get("line", 1)),
			String(issue.get("rule", "unknown_rule")),
			String(issue.get("message", "")),
		])

		printed_count += 1
		if printed_count >= issue_limit && issues.size() > issue_limit:
			lines.append("Output truncated after %d issues." % issue_limit)
			break

	return lines

static func report_to_json(report: Dictionary) -> String:
	return JSON.stringify(report, "\t")

static func lint_source(source: String, file_path: String, config: Dictionary) -> Array[Dictionary]:
	var issues: Array[Dictionary] = []
	var lines: PackedStringArray = source.split("\n", true)
	var consecutive_blank_lines := 0
	var unofficial_state := {
		"pending_export_annotation": false,
		"pending_onready_annotation": false,
		"last_member_order": -1,
		"last_function_order": -1,
	}

	for line_index in range(lines.size()):
		var line_number := line_index + 1
		var line := String(lines[line_index]).trim_suffix("\r")
		var stripped_line := line.strip_edges()
		var code_without_comment := _strip_comment_outside_strings(line)
		var code_without_strings := _strip_strings(code_without_comment)
		var stripped_code := code_without_comment.strip_edges()
		if stripped_line == "":
			consecutive_blank_lines += 1
			if bool(config["unofficial_no_multiple_blank_lines"]) and consecutive_blank_lines > 1:
				issues.append(_make_issue(
					file_path,
					line_number,
					RULE_UNOFFICIAL_MULTIPLE_BLANK_LINES,
					"Avoid multiple consecutive blank lines"
				))
		else:
			consecutive_blank_lines = 0

		if bool(config["max_line_length_enabled"]):
			var max_line_length := int(config["max_line_length"])
			if line.length() > max_line_length:
				issues.append(_make_issue(
					file_path,
					line_number,
					RULE_MAX_LINE_LENGTH,
					"Line exceeds max length (%d > %d)" % [line.length(), max_line_length]
				))

		if bool(config["indent_tabs_only"]) and _has_space_indentation(line):
			issues.append(_make_issue(
				file_path,
				line_number,
				RULE_INDENT_TABS,
				"Use tabs for indentation instead of leading spaces"
			))

		if bool(config["double_quotes"]) and _contains_single_quoted_string(code_without_comment):
			issues.append(_make_issue(
				file_path,
				line_number,
				RULE_DOUBLE_QUOTES,
				"Prefer double quotes unless single quotes avoid escaping double quotes"
			))

		if bool(config["prefer_english_boolean_operators"]) and _contains_c_style_boolean_operator(code_without_strings):
			issues.append(_make_issue(
				file_path,
				line_number,
				RULE_BOOLEAN_OPERATORS,
				"Prefer and/or/not over &&/||/!"
			))

		if _is_top_level_line(line):
			_lint_unofficial_top_level_line(
				stripped_line,
				stripped_code,
				line_number,
				file_path,
				config,
				issues,
				unofficial_state
			)

	return issues

static func _ensure_default_setting(setting_name: String, default_value: Variant) -> bool:
	if ProjectSettings.has_setting(setting_name):
		return false

	ProjectSettings.set_setting(setting_name, default_value)
	ProjectSettings.set_initial_value(setting_name, default_value)
	return true

static func _register_project_setting_infos() -> void:
	_register_setting_info(
		SETTING_ENABLED,
		TYPE_BOOL,
		"Enable or disable Godotidy linting."
	)
	_register_setting_info(
		SETTING_INCLUDE_PATHS,
		TYPE_PACKED_STRING_ARRAY,
		"Project directories to lint recursively (for example: res://)."
	)
	_register_setting_info(
		SETTING_EXCLUDE_PATHS,
		TYPE_PACKED_STRING_ARRAY,
		"Project directories to skip recursively (for example: res://addons)."
	)

	_register_setting_info(
		SETTING_MAX_LINE_LENGTH_ENABLED,
		TYPE_BOOL,
		"Enable max line length checks from the official style guide."
	)
	_register_setting_info(
		SETTING_MAX_LINE_LENGTH_VALUE,
		TYPE_INT,
		"Maximum allowed characters per line before reporting an issue."
	)
	_register_setting_info(
		SETTING_INDENT_TABS,
		TYPE_BOOL,
		"Prefer tabs over spaces for indentation."
	)
	_register_setting_info(
		SETTING_DOUBLE_QUOTES,
		TYPE_BOOL,
		"Prefer double-quoted strings (single quotes allowed when avoiding escapes)."
	)
	_register_setting_info(
		SETTING_PREFER_ENGLISH_BOOLEAN_OPERATORS,
		TYPE_BOOL,
		"Prefer and/or/not over C-style &&/||/! operators."
	)

	_register_setting_info(
		SETTING_UNOFFICIAL_MEMBER_ORDER,
		TYPE_BOOL,
		"Enforce member order: signal, const, enum, @export, @onready, var."
	)
	_register_setting_info(
		SETTING_UNOFFICIAL_FUNCTION_ORDER,
		TYPE_BOOL,
		"Enforce function order: lifecycle callbacks, private helpers, then public methods."
	)
	_register_setting_info(
		SETTING_UNOFFICIAL_EXTRA_LIFECYCLE_FUNCTIONS,
		TYPE_PACKED_STRING_ARRAY,
		"Additional function names treated as lifecycle (e.g. before_each, after_each for GUT)."
	)
	_register_setting_info(
		SETTING_UNOFFICIAL_NO_MULTIPLE_BLANK_LINES,
		TYPE_BOOL,
		"Disallow more than one consecutive blank line."
	)

static func _register_setting_info(setting_name: String, setting_type: int, description: String) -> void:
	var setting_info := {
		"name": setting_name,
		"type": setting_type,
		"hint": PROPERTY_HINT_NONE,
		"hint_string": description,
	}
	ProjectSettings.add_property_info(setting_info)

static func _to_packed_string_array(value: Variant) -> PackedStringArray:
	if value is PackedStringArray:
		return value

	if value is Array:
		var values := PackedStringArray()
		for item in value:
			values.append(String(item))
		return values

	return PackedStringArray()

static func _collect_gd_files(include_paths: PackedStringArray, exclude_paths: PackedStringArray) -> PackedStringArray:
	var files := PackedStringArray()
	for include_path in include_paths:
		var normalized_include_path := _normalize_res_path(include_path)
		if normalized_include_path == "":
			continue

		_collect_gd_files_in_dir(normalized_include_path, exclude_paths, files)

	return files

static func _collect_gd_files_in_dir(path: String, exclude_paths: PackedStringArray, out_files: PackedStringArray) -> void:
	if _is_excluded_path(path, exclude_paths):
		return

	var dir := DirAccess.open(path)
	if dir == null:
		return

	dir.list_dir_begin()
	while true:
		var entry := dir.get_next()
		if entry == "":
			break

		if entry == "." or entry == "..":
			continue

		var full_path := _join_paths(path, entry)
		if _is_excluded_path(full_path, exclude_paths):
			continue

		if dir.current_is_dir():
			_collect_gd_files_in_dir(full_path, exclude_paths, out_files)
		elif full_path.ends_with(".gd"):
			out_files.append(full_path)

	dir.list_dir_end()

static func _is_excluded_path(path: String, exclude_paths: PackedStringArray) -> bool:
	var normalized_path := _normalize_res_path(path)
	for exclude_path in exclude_paths:
		var normalized_exclude_path := _normalize_res_path(exclude_path)
		if normalized_exclude_path == "":
			continue

		if normalized_path == normalized_exclude_path:
			return true
		if normalized_path.begins_with("%s/" % normalized_exclude_path):
			return true

	return false

static func _normalize_res_path(path: String) -> String:
	var normalized := path.strip_edges()
	if normalized == "":
		return ""

	if not normalized.begins_with("res://"):
		normalized = "res://%s" % normalized.trim_prefix("/")

	if normalized.ends_with("/") and normalized != "res://":
		normalized = normalized.trim_suffix("/")

	return normalized

static func _join_paths(left: String, right: String) -> String:
	if left.ends_with("/"):
		return left + right
	return "%s/%s" % [left, right]

static func _strip_comment_outside_strings(line: String) -> String:
	var in_single_quote := false
	var in_double_quote := false
	var is_escaped := false

	for char_index in range(line.length()):
		var char := line.substr(char_index, 1)
		if is_escaped:
			is_escaped = false
			continue

		if char == "\\" and (in_single_quote or in_double_quote):
			is_escaped = true
			continue

		if char == "\"" and not in_single_quote:
			in_double_quote = not in_double_quote
			continue

		if char == "'" and not in_double_quote:
			in_single_quote = not in_single_quote
			continue

		if char == "#" and not in_single_quote and not in_double_quote:
			return line.substr(0, char_index)

	return line

static func _strip_strings(code: String) -> String:
	var output := ""
	var in_single_quote := false
	var in_double_quote := false
	var is_escaped := false

	for char_index in range(code.length()):
		var char := code.substr(char_index, 1)
		if is_escaped:
			is_escaped = false
			if in_single_quote or in_double_quote:
				output += " "
			else:
				output += char
			continue

		if char == "\\" and (in_single_quote or in_double_quote):
			is_escaped = true
			output += " "
			continue

		if char == "\"" and !in_single_quote:
			in_double_quote = !in_double_quote
			output += " "
			continue

		if char == "'" and !in_double_quote:
			in_single_quote = !in_single_quote
			output += " "
			continue

		if in_single_quote or in_double_quote:
			output += " "
			continue

		output += char

	return output

static func _has_space_indentation(line: String) -> bool:
	for char_index in range(line.length()):
		var char := line.substr(char_index, 1)
		if char == "\t":
			continue
		if char == " ":
			return true
		return false

	return false

static func _contains_single_quoted_string(code: String) -> bool:
	var in_double_quote := false
	var in_single_quote := false
	var single_quote_contains_double_quote := false
	var is_escaped := false

	for char_index in range(code.length()):
		var char := code.substr(char_index, 1)
		if is_escaped:
			is_escaped = false
			continue

		if char == "\\" and (in_single_quote or in_double_quote):
			is_escaped = true
			continue

		if char == "\"" and not in_single_quote:
			in_double_quote = not in_double_quote
			continue

		if char == "'" and not in_double_quote:
			if in_single_quote:
				if not single_quote_contains_double_quote:
					return true
				in_single_quote = false
				single_quote_contains_double_quote = false
			else:
				in_single_quote = true
				single_quote_contains_double_quote = false
			continue

		if in_single_quote and char == "\"":
			single_quote_contains_double_quote = true

	return false

static func _contains_c_style_boolean_operator(code: String) -> bool:
	if code.find("&&") != -1 or code.find("||") != -1:
		return true

	for char_index in range(code.length()):
		if code.substr(char_index, 1) != "!":
			continue

		var next_char := ""
		if char_index + 1 < code.length():
			next_char = code.substr(char_index + 1, 1)

		if next_char == "=":
			continue

		return true

	return false

static func _lint_unofficial_top_level_line(
	stripped_line: String,
	stripped_code: String,
	line_number: int,
	file_path: String,
	config: Dictionary,
	issues: Array[Dictionary],
	state: Dictionary
) -> void:
	if stripped_line == "" or stripped_line.begins_with("#"):
		return

	var has_annotation := stripped_line.begins_with("@")
	var contains_var_declaration := _line_contains_var_declaration(stripped_line)

	if has_annotation:
		if _line_contains_export_annotation(stripped_line):
			state["pending_export_annotation"] = true
		if _line_contains_onready_annotation(stripped_line):
			state["pending_onready_annotation"] = true
		if not contains_var_declaration:
			return

	var member_kind := _top_level_member_kind(
		stripped_line,
		bool(state["pending_export_annotation"]),
		bool(state["pending_onready_annotation"])
	)
	if member_kind != "":
		if bool(config["unofficial_member_declaration_order"]):
			_check_unofficial_member_order(member_kind, line_number, file_path, issues, state)

		state["pending_export_annotation"] = false
		state["pending_onready_annotation"] = false
		return

	var function_name := _extract_function_name(stripped_code)
	if function_name != "":
		if bool(config["unofficial_function_order"]):
			_check_unofficial_function_order(function_name, line_number, file_path, issues, state, PackedStringArray(config["unofficial_extra_lifecycle_functions"]))

		state["pending_export_annotation"] = false
		state["pending_onready_annotation"] = false
		return

	state["pending_export_annotation"] = false
	state["pending_onready_annotation"] = false

static func _check_unofficial_member_order(
	member_kind: String,
	line_number: int,
	file_path: String,
	issues: Array[Dictionary],
	state: Dictionary
) -> void:
	var member_order := _member_order_index(member_kind)
	if member_order == -1:
		return

	var last_member_order := int(state["last_member_order"])
	if last_member_order != -1 and member_order < last_member_order:
		issues.append(_make_issue(
			file_path,
			line_number,
			RULE_UNOFFICIAL_MEMBER_ORDER,
			"Member order should be: signal, const, enum, @export, @onready, var"
		))

	if member_order > last_member_order:
		state["last_member_order"] = member_order

static func _check_unofficial_function_order(
	function_name: String,
	line_number: int,
	file_path: String,
	issues: Array[Dictionary],
	state: Dictionary,
	extra_lifecycle: PackedStringArray = PackedStringArray()
) -> void:
	var function_order := _function_order_index(function_name, extra_lifecycle)
	var last_function_order := int(state["last_function_order"])

	if last_function_order != -1 and function_order < last_function_order:
		issues.append(_make_issue(
			file_path,
			line_number,
			RULE_UNOFFICIAL_FUNCTION_ORDER,
			"Function order should be: lifecycle, private (_-prefixed), then public"
		))

	if function_order > last_function_order:
		state["last_function_order"] = function_order

static func _top_level_member_kind(
	stripped_line: String,
	has_pending_export_annotation: bool,
	has_pending_onready_annotation: bool
) -> String:
	if stripped_line.begins_with("signal "):
		return "signal"
	if stripped_line.begins_with("const "):
		return "const"
	if stripped_line.begins_with("enum "):
		return "enum"
	if not _line_contains_var_declaration(stripped_line):
		return ""

	var has_export_annotation := has_pending_export_annotation or _line_contains_export_annotation(stripped_line)
	var has_onready_annotation := has_pending_onready_annotation or _line_contains_onready_annotation(stripped_line)

	if has_export_annotation:
		return "export_var"
	if has_onready_annotation:
		return "onready_var"
	return "var"

static func _member_order_index(member_kind: String) -> int:
	match member_kind:
		"signal":
			return 0
		"const":
			return 1
		"enum":
			return 2
		"export_var":
			return 3
		"onready_var":
			return 4
		"var":
			return 5
		_:
			return -1

static func _function_order_index(function_name: String, extra_lifecycle: PackedStringArray = PackedStringArray()) -> int:
	if LIFECYCLE_FUNCTION_NAMES.has(function_name) || extra_lifecycle.has(function_name):
		return 0
	if function_name.begins_with("_"):
		return 1
	return 2

static func _line_contains_var_declaration(stripped_line: String) -> bool:
	if stripped_line.begins_with("var "):
		return true
	return stripped_line.find(" var ") != -1

static func _line_contains_export_annotation(stripped_line: String) -> bool:
	if stripped_line.find("@export") == -1:
		return false

	return (
		stripped_line.find("@export_group") == -1
		and stripped_line.find("@export_subgroup") == -1
		and stripped_line.find("@export_category") == -1
	)

static func _line_contains_onready_annotation(stripped_line: String) -> bool:
	return stripped_line.find("@onready") != -1

static func _extract_function_name(stripped_code: String) -> String:
	var declaration := stripped_code
	if declaration.begins_with("static func "):
		declaration = declaration.substr(12).strip_edges()
	elif declaration.begins_with("func "):
		declaration = declaration.substr(5).strip_edges()
	else:
		return ""

	return _extract_identifier(declaration)

static func _extract_identifier(text: String) -> String:
	if text == "":
		return ""

	var first_char := text.substr(0, 1)
	if not _is_identifier_start_char(first_char):
		return ""

	var length := 1
	while length < text.length():
		var char := text.substr(length, 1)
		if not _is_identifier_char(char):
			break
		length += 1

	return text.substr(0, length)

static func _is_identifier_start_char(char: String) -> bool:
	return char == "_" or (char >= "A" and char <= "Z") or (char >= "a" and char <= "z")

static func _is_identifier_char(char: String) -> bool:
	return _is_identifier_start_char(char) or (char >= "0" and char <= "9")

static func _is_top_level_line(line: String) -> bool:
	return not line.begins_with("\t") and not line.begins_with(" ")

static func _make_issue(file_path: String, line_number: int, rule: String, message: String) -> Dictionary:
	return {
		"file_path": file_path,
		"line": line_number,
		"rule": rule,
		"message": message,
	}
