@tool
extends EditorPlugin

class VersionExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "BadGameVersion"

	func _export_begin(features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		if not features.has("android"): return
		var version := str(get_option("version/name")).strip_edges()
		if version.is_empty(): version = str(ProjectSettings.get_setting("application/config/version", ""))
		add_file("res://build_version.txt",version.to_utf8_buffer(),false)

var exporter := VersionExport.new()

func _enter_tree() -> void:
	add_export_plugin(exporter)

func _exit_tree() -> void:
	remove_export_plugin(exporter)
