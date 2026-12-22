extends RefCounted
## Stores button positions in design-space, independent of screen pixel density.
## All points passed to this helper are in logical 960x540 game coordinates.

const BOUNDS := Rect2(0, 0, 960, 540)
const VERSION := 1
const DEFAULT_PATH := "user://badgame-controls.cfg"

var active_name: String = ""
var _active_id: int = 0
var _offset := Vector2.ZERO
var _before := Rect2()
var _path := DEFAULT_PATH
var _base: Dictionary = {}
var _rects: Dictionary = {}
var _blocked: Array[Rect2] = []

func setup(defaults: Dictionary, save_path: String = DEFAULT_PATH) -> void:
	cancel_drag()
	_base.clear()
	_blocked.clear()
	_path = save_path
	for raw_key in defaults:
		var r = defaults[raw_key]
		if typeof(r) != TYPE_RECT2:
			continue
		if not r.position.is_finite() or not r.size.is_finite() or not r.has_area() or not BOUNDS.encloses(r):
			continue
		_base[String(raw_key)] = r
	_rects = _base.duplicate()
	_restore()

func set_forbidden(areas: Array) -> void:
	cancel_drag()
	_blocked.clear()
	for area in areas:
		if typeof(area) == TYPE_RECT2 and area.has_area():
			_blocked.append(area)
	if not _all_valid(_rects):
		reset_defaults()

func rect_for(key: String) -> Rect2:
	return _rects.get(key, Rect2())

func hit_test(point: Vector2) -> String:
	for name in _rects:
		if rect_for(name).has_point(point):
			return String(name)
	return ""

func begin_drag(pointer_id: int, point: Vector2) -> bool:
	if not active_name.is_empty() or not point.is_finite():
		return false
	var name := hit_test(point)
	if name.is_empty():
		return false
	active_name = name
	_active_id = pointer_id
	_before = rect_for(name)
	_offset = point - _before.position
	return true

func drag_to(pointer_id: int, point: Vector2) -> bool:
	if active_name.is_empty() or pointer_id != _active_id or not point.is_finite():
		return false
	var pos := (point - _offset).clamp(BOUNDS.position, BOUNDS.end - _before.size)
	_rects[active_name] = Rect2(pos, _before.size)
	return true

func end_drag(pointer_id: int, point: Vector2) -> bool:
	if active_name.is_empty() or pointer_id != _active_id:
		return false
	var ok := drag_to(pointer_id, point) and _all_valid(_rects)
	if not ok:
		_rects[active_name] = _before
	active_name = ""
	return ok

func cancel_drag() -> void:
	if not active_name.is_empty():
		_rects[active_name] = _before
	active_name = ""

func reset_defaults() -> void:
	cancel_drag()
	_rects = _base.duplicate()

func save_layout() -> Error:
	# Never persist an unfinished drag, an unvalidated layout or a non-user path.
	if not active_name.is_empty() or not _all_valid(_rects) or not _valid_path():
		return ERR_INVALID_DATA
	var config := ConfigFile.new()
	config.set_value("layout", "version", VERSION)
	for name in _rects:
		config.set_value("positions", name, rect_for(name).position)
	var temp := _path + ".tmp"
	var err := config.save(temp)
	if err != OK:
		return err
	var source := ProjectSettings.globalize_path(temp)
	err = DirAccess.rename_absolute(source, ProjectSettings.globalize_path(_path))
	if err != OK:
		DirAccess.remove_absolute(source)
	return err

func _valid_path() -> bool:
	return _path.begins_with("user://") and not _path.contains("..") and not _path.ends_with("/")

func _restore() -> void:
	if not _valid_path() or not FileAccess.file_exists(_path):
		return
	var cfg := ConfigFile.new()
	if cfg.load(_path) != OK or cfg.get_value("layout", "version", -1) != VERSION:
		return
	var proposed := _base.duplicate()
	for name in _base:
		var r: Rect2 = _base[name]
		# v1 stored two climb buttons. Retain the former down location and all
		# other customised bindings; the obsolete up action is not imported.
		var old_key = "climb_down" if name=="drop" and not cfg.has_section_key("positions","drop") else name
		var pos = cfg.get_value("positions", old_key, r.position)
		if typeof(pos) != TYPE_VECTOR2 or not pos.is_finite():
			return
		proposed[name] = Rect2(pos, r.size)
	if _all_valid(proposed):
		_rects = proposed

func _all_valid(rects: Dictionary) -> bool:
	var checked: Array[Rect2] = []
	for name in rects:
		var r: Rect2 = rects[name]
		if not r.position.is_finite() or not BOUNDS.encloses(r):
			return false
		for other in checked:
			if r.intersects(other):
				return false
		for area in _blocked:
			# A built-in position stays reachable after a reset even if a future
			# release adds HUD chrome over an existing default button.
			if r.intersects(area) and r != _base[name]:
				return false
		checked.append(r)
	return true
