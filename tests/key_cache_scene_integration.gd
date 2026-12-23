extends SceneTree
# Independent real Arena integration, after logic and art are joined. World route
# traversal is validated separately by the physics suite; here use exact feet
# to isolate action dispatch, canvas/HUD, economy and persistence.
const R:=preload("res://game/run_model.gd")
const Loot:=preload("res://game/loot_props.gd")
var checks:=0
var failures:=0
var draws:=0

func _initialize()->void:
	call_deferred("exercise")

func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func tap(a,r:Rect2,id:int=1)->void:
	for down in [true,false]:
		var ev:=InputEventScreenTouch.new()
		ev.index=id
		ev.pressed=down
		ev.position=a.get_global_transform_with_canvas()*r.get_center()
		a._input(ev)

func key(a)->void:
	var e:=InputEventKey.new()
	e.keycode=KEY_F
	e.pressed=true
	a._input(e)

func stand(r,p:Vector2)->void:
	r.p=p
	r.v=Vector2.ZERO
	r.grounded=true
	r.climbing=false
	r.dropping_through=false

func paint(a)->void:
	var old:=draws
	a.queue_redraw()
	await process_frame
	await process_frame
	ck(draws>old,"actual scene drew the current key state")

func setup(a,hero:int,seed_value:int)->void:
	a.begin(hero)
	var m=a.model
	m.prepare_run(hero,seed_value)
	m.begin_prepared_stage()
	m.stage=3
	m.enter_stage()
	m.foes.clear()
	a.overlay=""
	a.update_home_visibility()

func cache(m)->Dictionary:
	for o:Dictionary in m.loot.objects:
		if o.has("key_cache"): return o
	return {}

func exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.set_process(false)
	a.soundscape.set_muted(true)
	a.hero_unlocks.archer_unlocked=true
	a.hero_unlocks.butcher_unlocked=true
	a.draw.connect(func(): draws+=1)
	await process_frame
	var w=R.World.new()
	var seeds:Array[int]=[]
	var plain:=-1
	for seed in 128:
		w.generate(seed)
		var present:=false
		for o:Dictionary in w.loot_props(3):
			if o.has("key_cache"): present=true
		if present and seeds.size()<2: seeds.append(seed)
		if not present and plain<0: plain=seed
		if seeds.size()==2 and plain>=0: break
	ck(seeds.size()==2 and plain>=0,"key variants and ordinary seed exist")
	if seeds.size()<2 or plain<0: a.queue_free();await process_frame;quit(1);return
	for hero in 3:
		for n in seeds.size():
			var physical:=Vector2i(1280,720) if n==0 else Vector2i(1600,720)
			root.size=physical
			await process_frame
			await process_frame
			var view:=root.get_visible_rect()
			a.layout_view(view,view if n==0 else view.grow_individual(-90,-12,-15,-10))
			setup(a,hero,seeds[n])
			var m=a.model
			var o=cache(m)
			ck(not o.is_empty(),"real night scene contains the canonical locked chest")
			if o.is_empty(): continue
			var original_money:int=m.shop.gold
			var gear:Array=m.shop.equipment.duplicate()
			var consumables:Array=m.shop.consumables.duplicate()
			var q:Vector2=o.key_cache.foot
			var chest:Vector2=o.foot
			var payout:int=o.gold
			var btn:Rect2=a.hud_action_rect("loot")
			var start:Dictionary=m.loot.key_cache_snapshot(m)
			ck(start.phase=="waiting" and Loot.locked(o),"uncollected key and locked canonical chest")
			stand(m,chest);a.cam=chest.x-430.0
			ck(m.world_action().is_empty() and m.loot.near_locked_chest(m),"closed chest shows hint but no action")
			ck(a.at(btn.get_center())!="loot","locked hint is untappable")
			tap(a,btn);key(a)
			ck(m.shop.gold==original_money and o.state=="ready","cannot take gold through either input path")
			await paint(a)
			stand(m,q);m.grounded=false;a.cam=q.x-430.0
			ck(m.world_action().is_empty(),"airborne hero cannot take the key")
			tap(a,btn);key(a)
			ck(m.loot.key_cache_snapshot(m).phase=="waiting","in-air F/touch did not collect")
			stand(m,q)
			ck(m.world_action()=="key_pickup" and a.at(btn.get_center())=="loot","physical key has shared F/touch action")
			await paint(a)
			if n==0: tap(a,btn)
			else: key(a)
			var got:Dictionary=m.loot.key_cache_snapshot(m)
			ck(got.phase=="carrying" and got.picked_at>=0.0,"actual interaction collects a key once")
			var paid_at:float=got.picked_at
			tap(a,btn);key(a)
			ck(m.loot.key_cache_snapshot(m).picked_at==paid_at and m.shop.gold==original_money,"retapping key cannot duplicate loot")
			ck(m.shop.equipment==gear and m.shop.consumables==consumables,"no gear/consumable slot taken")
			await paint(a)
			m.enter_stage()
			m.foes.clear()
			ck(m.loot.key_cache_snapshot(m).phase=="carrying","stage reentry keeps key, no duplication")
			o=cache(m)
			stand(m,chest);a.cam=chest.x-430.0
			ck(m.world_action()=="chest" and a.at(btn.get_center())=="loot","carrying the key unlocks chest action")
			await paint(a)
			if n==0:key(a)
			else:tap(a,btn)
			ck(m.loot.key_cache_snapshot(m).phase=="spent" and o.state=="open" and m.shop.gold==original_money+payout,"existing chest pays exactly once and consumes key")
			await paint(a)
			key(a);tap(a,btn);m.enter_stage()
			ck(m.loot.key_cache_snapshot(m).phase=="spent" and cache(m).state=="open" and m.shop.gold==original_money+payout,"repeat and stage reentry preserve receipt")
			ck(not m.final_boss_defeated and m.state=="combat","cache never completes the night stage")
			setup(a,hero,seeds[n])
			ck(m.loot.key_cache_snapshot(m).phase=="waiting" and Loot.locked(cache(m)),"new run reset only its own key")
	# The unmodified seed's ordinary epic chest is still actionable without a key.
	setup(a,0,plain)
	var m=a.model
	ck(m.loot.key_cache_snapshot(m).is_empty(),"ordinary seed has no key state")
	for o in m.loot.objects:
		if o.kind!=Loot.CHEST: continue
		stand(m,o.foot)
		var money:int=m.shop.gold
		key(a)
		ck(o.state=="open" and m.shop.gold==money+o.gold,"ordinary epic chest still opens normally")
	a.queue_free()
	await process_frame
	await process_frame
	print("Key cache integration (real Arena F/touch/HUD): ",checks," checks, ",failures," failures, ",draws," draws.")
	quit(1 if failures else 0)
