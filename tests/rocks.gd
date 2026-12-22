extends SceneTree
func _initialize():
    call_deferred("probe")
func probe():
    var scene = load("res://game/arena.tscn").instantiate()
    root.add_child(scene)
    await process_frame
    var m = scene.model
    if m.state != "menu": quit(10); return
    scene.pointer_down(0,Vector2(470,218))
    if m.state != "combat" or m.foes.size()!=5: quit(11); return
    if m.hp != 680 or m.mana != 279: quit(12); return
    var rock = m.ROCKS[0]
    for i in 45: m.move(1.0/60,1)
    if not is_equal_approx(m.p.x,rock.position.x-m.PLAYER_HALF): quit(13); return
    m.jump()
    for i in 24: m.move(1.0/60,1)
    for i in 50: m.move(1.0/60,0)
    if not m.grounded or not is_equal_approx(m.p.y,rock.position.y): quit(14); return
    for i in 48: m.move(1.0/60,1)
    if not m.grounded or not is_equal_approx(m.p.y,m.FLOOR): quit(15); return
    print("BadGame menu, 5 enemies, exact hero stats, rock side, jump, standing and walk-off pass")
    quit()
