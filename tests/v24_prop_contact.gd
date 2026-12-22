extends SceneTree
# Audit actual stage data with production textures, then exercise the live
# scene. No mocked terrain collision or alteration to the random generator.
const Contact := preload("res://game/prop_contact.gd")
const World := preload("res://game/world.gd")
const Wood := preload("res://game/regional_wood.gd")
var errors := PackedStringArray()
var draws := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)
		if errors.size()<=12: push_error(label)

func _initialize() -> void: call_deferred("exercise")

func exercise() -> void:
	var arena=load("res://game/arena.tscn").instantiate()
	root.add_child(arena)
	arena.soundscape.set_muted(true)
	arena.set_physics_process(false)
	arena.set_process(false)
	arena.draw.connect(func(): draws+=1)
	var world := World.new()
	var measured := {"floor":0,"deck":0,"rock":0}
	var delta := Vector2(INF,-INF)
	var stages := {}
	var kinds := {}
	var retained := 0
	for seed in range(128):
		world.generate(seed)
		for st in range(4):
			var rocks:=world.rocks(st)
			var decks:=world.scaffolds(st)
			for p in world.props(st):
				var r:=Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h)
				var shifted:Rect2=arena.prop_contact.seat(r,p.sprite,Vector2(p.x,p.y),st,World.FLOOR,decks,rocks)
				if p.sprite not in Contact.DRESSING:
					check(shifted==r,"Unrelated decor moved")
					retained+=1
					continue
				var kind:="floor" if is_equal_approx(p.y,World.FLOOR) else ""
				for top in decks:
					if is_equal_approx(p.y,top.position.y) and p.x>=top.position.x and p.x<=top.end.x: kind="deck"
				for top in rocks:
					if kind=="" and is_equal_approx(p.y,top.position.y) and p.x>=top.position.x and p.x<=top.end.x: kind="rock"
				check(kind!="","Fixture has genuinely floating authored decor")
				if kind=="": continue
				measured[kind]+=1
				stages[st]=true
				kinds[p.sprite]=true
				var offset:=shifted.end.y-r.end.y
				delta.x=minf(delta.x,offset)
				delta.y=maxf(delta.y,offset)
				check(shifted.position.x==r.position.x and shifted.size==r.size,"Contact shifts only y, without stretching art")
				check(offset>0.0 and offset<=7.0,"Wrong seating offset at %s / %s / %s: %s"%[seed,st,p.sprite,offset])
				if seed in [27,64]:
					var scrolled:=Rect2(r.position-Vector2(490,0),r.size)
					var also:Rect2=arena.prop_contact.seat(scrolled,p.sprite,Vector2(p.x,p.y),st,World.FLOOR,decks,rocks)
					check(also.position==shifted.position-Vector2(490,0),"Scroll changed grounding")
	check(measured.rock>0 and measured.deck>0 and measured.floor>0 and stages.size()==4 and kinds.size()==4,"Incomplete coverage")
	var floaty := Rect2(40,40,64,48)
	check(arena.prop_contact.seat(floaty,"prop_crates",Vector2(72,88),2,World.FLOOR,[],[]) == floaty,"Unattached dressing was dropped arbitrarily")
	arena.model.start(0,27)
	for seed in [27,64]:
		arena.model.world.generate(seed)
		for st in range(4):
			arena.model.stage=st
			arena.model.enter_stage()
			for prop in arena.model.props():
				if prop.sprite not in Contact.DRESSING: continue
				arena.cam=maxf(prop.x-440.0,0.0)
				break
			var prev:=draws
			arena.queue_redraw()
			await process_frame
			await process_frame
			check(draws>prev,"Actual stage did not render")
	arena.queue_free()
	await process_frame
	print("Prop contact: ",measured,", ",retained," other props unchanged, y shift %.2f..%.2f px, eight production draws"%[delta.x,delta.y])
	quit(0 if errors.is_empty() else 1)
