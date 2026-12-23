extends RefCounted
## Stores button positions in design-space, independent of screen pixel density.
## All points passed to this helper are in logical 960x540 game coordinates.

const BOUNDS := Rect2(0, 0, 960, 540)
const VERSION := 2
const CLASSIC:="classic"
const NORMAL:="normal"
const LARGE:={
	"left":Rect2(32,402,108,96),"right":Rect2(154,402,108,96),
	"drop":Rect2(104,306,90,82),
	"jump":Rect2(798,286,112,96),"attack":Rect2(794,396,136,112),
	"fury":Rect2(566,408,98,90),"mark":Rect2(676,392,102,94)
}
var profile:=CLASSIC
var selected:="attack"
var _profiles:Dictionary={}
var _defaults:Dictionary={}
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
	_base={}
	_blocked.clear()
	_path = save_path
	for raw_key in defaults:
		var r = defaults[raw_key]
		if typeof(r) != TYPE_RECT2:
			continue
		if not r.position.is_finite() or not r.size.is_finite() or not r.has_area() or not BOUNDS.encloses(r):
			continue
		_base[String(raw_key)] = r
	_defaults={CLASSIC:_base.duplicate()}
	if defaults.size()==LARGE.size() and defaults.has_all(LARGE.keys()):
		_defaults[NORMAL]=LARGE.duplicate()
	_profiles=_defaults.duplicate(true)
	profile=NORMAL if _defaults.has(NORMAL) else CLASSIC
	_restore()
	switch_to(profile)

func switch_to(key:String)->void:
	cancel_drag()
	if not _defaults.has(key): return
	profile=key
	_base=_defaults[key]
	_rects=_profiles[key]
	if not _all_valid(_rects): reset_defaults()
	selected="attack" if _rects.has("attack") else ""

func percent()->int:
	if not _base.has(selected): return 100
	return roundi(rect_for(selected).size.x/_base[selected].size.x*100)

func resize(delta:int)->bool:
	if active_name!="" or not _base.has(selected): return false
	var target:=clampi(percent()+delta,70,160)
	if target==percent(): return false
	var prev:=rect_for(selected)
	var size:Vector2=_base[selected].size*(target*.01)
	var ideal:=prev.get_center()-size*.5
	# Keep the centre if possible. Otherwise only move the edited button
	# to the nearest neighbouring edge, never across another control.
	var obstacles:=_blocked.duplicate()
	for key in _rects:
		if key!=selected: obstacles.append(rect_for(key))
	# Keep the visual gutter whenever possible. In a tight layout two edges
	# may touch without overlapping, just like when a button is dragged.
	for gap in [2.0,0.0]:
		var xs:=[ideal.x]
		var ys:=[ideal.y]
		for r in obstacles:
			xs.append_array([r.end.x+gap,r.position.x-size.x-gap])
			ys.append_array([r.end.y+gap,r.position.y-size.y-gap])
		var best:=prev
		var distance:=INF
		for x in xs:
			for y in ys:
				var pos:=Vector2(x,y).clamp(Vector2.ZERO,BOUNDS.end-size)
				var d:=pos.distance_squared_to(ideal)
				if d>=distance: continue
				var candidate:=Rect2(pos,size)
				if not candidate.has_point(prev.get_center()): continue
				_rects[selected]=candidate
				if _all_valid(_rects):
					best=candidate
					distance=d
		_rects[selected]=best
		if best!=prev: return true
	return false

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
	selected=name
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
	_profiles[profile]=_rects

func save_layout() -> Error:
	# Never persist an unfinished drag, an unvalidated layout or a non-user path.
	if not active_name.is_empty() or not _all_valid(_rects) or not _valid_path():
		return ERR_INVALID_DATA
	var config := ConfigFile.new()
	config.set_value("layout", "version", VERSION)
	config.set_value("layout","profile",profile)
	for key in _profiles:
		for name in _profiles[key]:
			config.set_value(key,name,_profiles[key][name])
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
	if cfg.load(_path)!=OK: return
	var version=cfg.get_value("layout","version",-1)
	if version==1:
		profile=CLASSIC
		var proposed:Dictionary=_defaults[CLASSIC].duplicate()
		for name in proposed:
			var key="climb_down" if name=="drop" and not cfg.has_section_key("positions","drop") else name
			var pos=cfg.get_value("positions",key,proposed[name].position)
			if typeof(pos)!=TYPE_VECTOR2 or not pos.is_finite(): return
			proposed[name]=Rect2(pos,proposed[name].size)
		if _all_valid(proposed): _profiles[CLASSIC]=proposed
	elif version==VERSION:
		var saved=cfg.get_value("layout","profile",CLASSIC)
		if _defaults.has(saved): profile=saved
		for mode in _defaults:
			var proposed:Dictionary=_defaults[mode].duplicate()
			for name in proposed:
				var r=cfg.get_value(mode,name,proposed[name])
				if typeof(r)!=TYPE_RECT2 or not r.size.is_finite(): continue
				var ratio:Vector2=r.size/proposed[name].size
				if ratio.x<.699 or ratio.x>1.601 or absf(ratio.y-ratio.x)>.001: continue
				proposed[name]=r
			if _all_valid(proposed): _profiles[mode]=proposed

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
