extends SceneTree
var issues: Array[String] = []
func _initialize(): call_deferred("go")
func check(b: bool, label: String) -> void:
    if not b: issues.append(label)
func tap(g, id: int, p: Vector2, down: bool) -> void:
    var e=InputEventScreenTouch.new()
    e.index=id
    e.position=g.get_global_transform_with_canvas()*(p)
    e.pressed=down
    g._input(e)
func tick(g, nr: int) -> void:
    for _i in range(nr): g._physics_process(1.0/60)
func go():
    var scene=load("res://game/arena.tscn")
    var g=scene.instantiate()
    root.add_child(g)
    g.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
    await process_frame
    var path="user://badgame-two-thumb-%d.cfg" % OS.get_process_id()
    g.layout.setup(g.CONTROLS,path)
    g.layout.set_forbidden([Rect2(0,0,960,128)])
    g.open_overlay("layout")
    var old: Vector2=g.layout.rect_for("jump").get_center()
    var target=Vector2(638,373)
    tap(g,2,old,true)
    var d = InputEventScreenDrag.new()
    d.index=2
    d.position=g.get_global_transform_with_canvas()*(target)
    g._input(d)
    tap(g,2,target,false)
    check(FileAccess.file_exists(path),"settings saved")
    g.queue_free()
    await process_frame
    g=scene.instantiate()
    root.add_child(g)
    g.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
    await process_frame
    g.layout.setup(g.CONTROLS,path)
    g.layout.set_forbidden([Rect2(0,0,960,128)])
    check(g.layout.hit_test(old)=="" and g.layout.hit_test(target)=="jump","restored actual hit areas")
    g.begin(0)
    g.start_prepared()
    var m=g.model
    m.start(0,42)
    var first: Rect2=m.rocks()[0]
    for r in m.rocks():
        if r.position.x<first.position.x: first=r
    m.foes.resize(1)
    m.foes[0].x=m.gate_x()-100.0
    m.foes[0].home=m.foes[0].x
    var right: Vector2=g.layout.rect_for("right").get_center()
    m.p=Vector2(first.position.x-39,m.FLOOR)
    tap(g,1,right,true)
    var x: float=m.p.x
    tap(g,2,old,true); tap(g,2,old,false)
    tick(g,3)
    check(m.grounded and is_equal_approx(m.p.y,m.FLOOR) and m.p.x>x,"old Jump inert while moving")
    x=m.p.x
    tap(g,2,target,true); tap(g,2,target,false)
    tick(g,12)
    check(not m.grounded and m.p.y<m.FLOOR and m.p.x>x,"new Jump while holding Right")
    tick(g,12)
    tap(g,1,right,false)
    x=m.p.x
    tick(g,45)
    check(is_equal_approx(m.p.x,x),"release stops motion")
    check(m.grounded and is_equal_approx(m.p.y,first.position.y),"landed and stayed on rock")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    print("BadGame two-thumb saved layout: ",issues)
    quit(0 if issues.is_empty() else 1)
