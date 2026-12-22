extends SceneTree

const Layout = preload("res://game/control_layout.gd")
const BUTTONS := {
	"left": Rect2(23,449,82,72), "right": Rect2(113,449,82,72),
	"climb_up": Rect2(229,449,68,72), "climb_down": Rect2(306,449,68,72),
	"jump": Rect2(583,450,81,69), "fury": Rect2(673,450,78,69),
	"mark": Rect2(760,450,78,69), "attack": Rect2(847,440,92,81),
}
var failures := 0
var checks := 0

func expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	var path := "user://layout-test-%d.cfg" % OS.get_process_id()
	var area := Rect2(0,0,960,128)
	var l = Layout.new()
	l.setup(BUTTONS, path)
	l.set_forbidden([area])
	var old: Rect2 = BUTTONS["jump"]
	var anchor := old.position + Vector2(17,24)
	var drop := Vector2(405,325)
	expect(l.hit_test(anchor) == "jump", "default hit test")
	expect(l.begin_drag(3, anchor), "touch acquired")
	expect(not l.begin_drag(4,anchor) and not l.drag_to(4,drop) and not l.end_drag(4,drop), "second pointer ignored")
	expect(l.rect_for("jump") == old, "second pointer did not move button")
	expect(l.drag_to(3,drop), "drag preview")
	expect(l.save_layout() != OK, "preview not saved")
	expect(l.end_drag(3,drop), "valid touch drop")
	var moved: Rect2 = l.rect_for("jump")
	expect(moved.position == drop - Vector2(17,24) and moved.size == old.size, "anchor and size preserved")
	expect(l.hit_test(anchor) == "" and l.hit_test(drop) == "jump", "new hit area replaces old")
	expect(l.save_layout() == OK, "initial save")
	var restored = Layout.new()
	restored.setup(BUTTONS, path)
	restored.set_forbidden([area])
	expect(restored.rect_for("jump") == moved, "fresh instance restores position")
	expect(restored.begin_drag(-1,drop), "mouse pseudo-id supported")
	expect(not restored.end_drag(-1,Vector2(145,480)) and restored.rect_for("jump") == moved, "overlap snaps back")
	expect(restored.begin_drag(-1,drop) and not restored.end_drag(-1,Vector2(500,70)), "cannot drop over fixed UI")
	expect(restored.begin_drag(9,drop) and restored.end_drag(9,Vector2(-550,300)), "left edge clamps on drop")
	expect(restored.rect_for("jump").position.x == 0, "left clamp exact")
	var next: Rect2 = restored.rect_for("jump")
	expect(restored.begin_drag(0,next.get_center()) and restored.drag_to(0,Vector2(1200,1000)), "outside preview clamps")
	expect(restored.rect_for("jump").end == Vector2(960,540), "right/bottom clamp exact")
	restored.cancel_drag()
	expect(restored.rect_for("jump") == next and restored.active_name.is_empty(), "cancel restores previous")
	expect(restored.save_layout() == OK, "replace existing saved file")
	restored.reset_defaults()
	expect(restored.save_layout() == OK, "persist defaults")
	l.setup(BUTTONS,path)
	expect(l.rect_for("jump") == old, "reset persisted across restart")
	for bad in [Vector2(10000,500), "string", Vector2(NAN,0), BUTTONS["right"].position]:
		var broken := ConfigFile.new()
		broken.set_value("layout", "version", 1)
		broken.set_value("positions", "jump", bad)
		broken.save(path)
		l.setup(BUTTONS,path)
		expect(l.rect_for("jump") == old, "invalid saved position falls back")
	var broken := ConfigFile.new()
	broken.set_value("layout", "version", 123)
	broken.set_value("positions", "jump", Vector2(100,300))
	broken.save(path)
	l.setup(BUTTONS,path)
	expect(l.rect_for("jump") == old, "unknown file format falls back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Button layout: ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
