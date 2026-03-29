@tool
extends EditorPlugin

const TOOL_MENU_LABEL := "Godotidy: Run Lint"

func _enter_tree() -> void:
	GodotidyLintEngine.register_project_settings()
	add_tool_menu_item(TOOL_MENU_LABEL, Callable(self, "_on_run_lint_requested"))

func _exit_tree() -> void:
	remove_tool_menu_item(TOOL_MENU_LABEL)

func _on_run_lint_requested() -> void:
	var report := GodotidyLintEngine.run_project_lint()
	var lines: PackedStringArray = GodotidyLintEngine.report_to_lines(report)

	for line_index in range(lines.size()):
		var line := String(lines[line_index])

		if line_index > 0:
			push_warning("[Godotidy] %s" % line)

		print("[Godotidy] %s" % line)
