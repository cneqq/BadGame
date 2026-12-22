extends SceneTree
# Entry-point tests: touch/hold through the actual arena, not just atlas metadata.
const Motion := preload("res://game/actor_motion.gd")
var failures := PackedStringArray()
var count := 0

func _initialize() -> void: call_deferred("probe")
func check(v: bool,n: String) -> void:
	count+=1
	if not v: failures.append(n); push_error(n)

func probe() -> void:
	var arena = load("res://game/arena.tscn").instantiate()
	root.add_child(arena)
	arena.soundscape.set_muted(true) # Audio is exercised by its own signal/playback tests.
	arena.hero_unlocks.archer_unlocked=true # Isolate abilities; unlock is covered separately.
	arena.set_physics_process(false)
	var m = arena.model
	for a in Motion.HERO_SPRITES:
		for suffix in ["_body","_legs"]:
			var tex := load("res://assets/%s.svg" % (a+suffix)) as Texture2D # Legacy fallback; no eager upload of unused old character atlases.
			check(tex!=null and tex.get_size()==Motion.HERO_CELL*Vector2(8,4),"Imported hero sheet "+a+suffix)
	for e in Motion.ENEMY_SPRITES:
		var tex: Texture2D = arena.tex[e+"_motion"]
		check(tex!=null and tex.get_size()==Motion.FOE_CELL*Vector2(8,3),"Imported enemy sheet "+e)
	for hero in [0,1]:
		arena.menu()
		arena.pointer_down(1,arena.home_art.action_rect(0).get_center())
		arena.pointer_up(1,arena.home_art.action_rect(0).get_center())
		arena.pointer_down(1,arena.HERO_PICK[hero].get_center())
		arena.pointer_down(1,arena.GUIDEBACK.get_center())
		check(m.state=="combat" and m.hero==hero,"Selected hero in normal arena")
		arena.pointer_down(2,arena.layout.rect_for("right").get_center())
		var observed: Dictionary = {}
		for step in range(22):
			arena._physics_process(1./60.)
			var f := Motion.hero_frames(m,arena.stride_turns)
			observed[f.x]=true
		check(observed.size()>=6,"Distinct contact/passing/stride frames while moving")
		arena.pointer_down(3,arena.layout.rect_for("attack").get_center())
		arena.pointer_up(3,Vector2.ZERO)
		var init := Motion.hero_frames(m,arena.stride_turns)
		check(m.hit_cd>0,"Immediate original cooldown")
		var planted_x: float = m.p.x
		var strikes: Dictionary = {}
		if hero==0:
			check(init.y==1 and init.w==2,"Hunter can run and strike")
		else:
			check(init.y==2 and init.w==2 and m.arrows.is_empty(),"Moving archer plants both feet and draws before release")
			check(m.archer_plant>0,"Movement lock starts on accepted input")
			for step in range(5):
				var frame := Motion.hero_frames(m,arena.stride_turns)
				if frame.w==2: strikes[frame.z]=true
				arena._physics_process(1./60.)
				check(is_equal_approx(m.p.x,planted_x) and m.arrows.is_empty(),"No horizontal movement or arrow at draw tick %d" % step)
			arena._physics_process(1./60.)
			var release := Motion.hero_frames(m,arena.stride_turns)
			check(m.arrows.size()==1 and release.y==2 and release.z==1,"Actual arrow and release sprite on the same tick")
			check(is_equal_approx(m.p.x,planted_x),"Feet stay planted through release")
			for step in range(6):
				strikes[Motion.hero_frames(m,arena.stride_turns).z]=true
				arena._physics_process(1./60.)
			check(m.p.x>planted_x+4 and Motion.hero_frames(m,arena.stride_turns).y==1,"Held direction resumes running without a retap")
		var timestamp: float = m.visual_attack_at
		m.attack()
		check(m.visual_attack_at==timestamp,"Blocked duplicate tap cannot restart art")
		for step in range(39):
			var f := Motion.hero_frames(m,arena.stride_turns)
			if f.w==2: strikes[f.z]=true
			arena._physics_process(1./60.)
		check(strikes.size()>=7 and strikes.has(0) and strikes.has(7),"Distinct anticipation/release/follow-through keys")
		check(Motion.hero_frames(m,arena.stride_turns).w!=2,"Attack recovers without holding the last pose")
		arena.pointer_up(2,Vector2.ZERO)
		m.jump()
		check(Motion.hero_frames(m,arena.stride_turns).y==3,"Jump uses an aerial pose")
		if hero==1:
			var before: int = m.arrows.size()
			m.ability(1)
			var airborne := Motion.hero_frames(m,arena.stride_turns)
			check(airborne.y==3 and airborne.w==2 and airborne.z==1,"Airborne volley releases with jump pose")
			check(m.arrows.size()==before+3 and m.archer_plant==0.0,"Airborne volley keeps existing arrow timing")
		m.enter_stage()
		check(Motion.hero_frames(m,arena.stride_turns).w!=2,"No stale attack on next map")
		for e in m.foes:
			e.wind=e.windup*.20
			var wind := Motion.foe_frames(e,m.elapsed)
			check(wind.y==1 and wind.x>=5,"Anticipation follows model wind "+e.sprite)
			e.wind=0.
			e.cooldown=e.recovery
			check(Motion.foe_frames(e,m.elapsed)==Vector2i(0,2),"Enemy goes to release at actual impact "+e.sprite)
	arena.queue_free()
	await process_frame
	print("actor_motion_v4: %d checks, %d failed" % [count,failures.size()])
	quit(0 if failures.is_empty() else 1)
