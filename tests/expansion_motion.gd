extends SceneTree

const Run:=preload("res://game/run_model.gd")
const Loot:=preload("res://game/loot_props.gd")
const Ink:=preload("res://game/loot_ink.gd")
const Motion:=preload("res://game/expansion_motion.gd")
const Gallery:=preload("res://game/motion_gallery.gd")
const Draft:=preload("res://tests/fixtures/passive_draft_fixture.gd")
const ShopTree:=preload("res://game/shop_tree_ink.gd")
const DT:=1.0/60.0
var checks:=0
var errors:=0

func check(ok:bool,message:String) -> void:
	checks+=1
	if not ok:
		push_error(message);errors+=1

func _initialize() -> void: call_deferred("exercise")

func tap(v,rect:Rect2) -> void:
	for active in [true,false]:
		var ev:=InputEventScreenTouch.new();ev.index=0;ev.pressed=active
		ev.position=v.get_global_transform_with_canvas()*rect.get_center()
		v._input(ev)

func view_at(a,obj:Dictionary,offset:Vector2=Vector2.ZERO) -> void:
	var p:Vector2=obj.foot+offset
	a.model.p=p;a.model.v=Vector2.ZERO;a.model.grounded=true
	a.cam=clampf(p.x-480.0,0,a.model.width()-960.0)

func paint(v,ink:Capture) -> void:
	ink.plays.clear();ink.rewards=0
	v.queue_redraw()
	await process_frame;await process_frame

func gallery_test() -> void:
	var gallery:=load("res://game/motion_gallery.tscn").instantiate() as Gallery
	root.add_child(gallery);gallery.set_process(false)
	var draws:Array[int]=[0]
	gallery.draw.connect(func(): draws[0]+=1)
	for key in gallery.motion.Bounds.RECTS:
		var tex:Texture2D=load("res://assets/expansion/atlases/"+key+".webp")
		check(tex!=null,"atlas loaded: "+key)
		for region:Rect2 in gallery.motion.Bounds.RECTS[key]:
			check(Rect2(Vector2.ZERO,tex.get_size()).encloses(region),"valid atlas region: "+key)
	for age in [-.5,.01,.16,.35,.55,.92,1.6]:
		gallery.ages.fill(age);gallery.queue_redraw()
		await process_frame;await process_frame
	check(draws[0]>=7,"real 20-cell gallery paints all idle/action/settled frames")
	tap(gallery,Rect2(400,295,58,50))
	check(is_zero_approx(gallery.ages[12]) and gallery.ages[11]>1.0,"gallery touch restarts exactly one loop")
	gallery.queue_free();await process_frame

func exercise() -> void:
	await gallery_test()
	var area=load(str(ProjectSettings.get_setting("application/run/main_scene"))).instantiate()
	root.add_child(area);area.set_process(false);area.set_physics_process(false);area.soundscape.set_muted(true)
	var ink:=Capture.new()
	area.expansion_motion=ink
	tap(area,area.home_art.action_rect(0));tap(area,area.HERO_PICK[0])
	if area.model.next_shop:
		check(area.model.state=="combat" and area.overlay=="","fresh next-shop run starts on plains")
		area.model.p=Vector2(area.model.gate_x(),area.model.floor_y_at(area.model.gate_x()))
		tap(area,area.GATE)
		check(Draft.on_arena(area),"first real portal and passive open shop")
		var starting:int=area.model.shop.gold
		tap(area,area.item_rect(0))
		check(area.model.shop.gold==starting and area.purchase_age>=1.0,"declined purchase paints no success")
		area.model.shop.add_gold(15) # Explicit test funds: the real next shop price is 35.
	var initial:int=area.model.shop.gold
	tap(area,area.item_rect(0))
	check(area.model.shop.gold<initial and area.purchase_kind=="purchase" and area.purchase_age==0.0,"actual shop purchase starts its one visual cue")
	await paint(area,ink)
	check(ink.count("purchase",0)==1,"actual shop draws purchase once")
	if area.model.next_shop:
		area.model.pending_stage=2;area.model.shop.add_gold(100)
		tap(area,area.item_rect(0));tap(area,ShopTree.action_rect(1))
		check(area.purchase_kind=="upgrade" and area.purchase_age==0.0,"actual path upgrade launches its clip")
		await paint(area,ink)
		check(ink.count("upgrade",0)==1,"upgrade clip appears above tree")
		area.model.pending_stage=3;area.model.shop.add_gold(10)
		tap(area,ShopTree.action_rect(3))
		check(area.purchase_kind=="branch" and area.purchase_age==0.0,"alternate branch launches its distinct clip")
		await paint(area,ink)
		check(ink.count("branch",0)==1,"alternate branch clip appears above tree")
		tap(area,ShopTree.CLOSE)
	tap(area,area.SHOP_START)
	check(area.model.state=="combat","real touch start enters combat")
	var r=area.model
	for stage in range(4):
		# Fixture switches the region, never the loot interaction or draw path.
		r.start(0,73);r.stage=stage;r.enter_stage();r.foes.clear()
		var chest:Dictionary={}
		var chest_count:=0
		for obj:Dictionary in r.loot.objects:
			if obj.kind==Loot.CHEST: chest=obj;chest_count+=1
		check(chest_count==1 and not chest.is_empty(),"one canonical chest, stage %d"%stage)
		if chest.is_empty(): continue
		var before:int=r.shop.gold
		if chest.has("key_cache"):
			view_at(area,chest.key_cache)
			check(r.world_action()=="key_pickup","key variant requires the actual optional pickup first")
			tap(area,area.hud_action_rect("loot"))
			await paint(area,ink)
			check(r.shop.gold==before and not Loot.locked(chest) and ink.rewards==0,"key pickup is not a coin payout")
		view_at(area,chest)
		r.advance(DT,0.0,false)
		check(r.shop.gold==before and chest.state=="ready" and Ink.age(chest,r.elapsed)<0,"standing on a chest doesn't open the discarded auto-demo")
		await paint(area,ink)
		check(ink.count(Ink.clip(chest),-1)==1 and ink.rewards==0,"correct rarity idle and no reward burst")
		tap(area,area.hud_action_rect("loot"));tap(area,area.hud_action_rect("loot"))
		check(chest.state=="open" and chest.motion_at==r.elapsed and r.shop.gold==before+chest.gold,"mobile touch opens and pays canonical chest once")
		await paint(area,ink)
		check(ink.count(Ink.clip(chest),0)==1 and ink.rewards==1,"one real chest clip and one legitimate reward visual")
		for i in range(32): r.advance(DT,0.0,false)
		await paint(area,ink)
		check(ink.count(Ink.clip(chest),1)==1 and ink.last_age(Ink.clip(chest))>.5,"late paint uses actual elapsed time")
		r.enter_stage()
		check(chest.state=="open" and r.shop.gold==before+chest.gold,"stage re-entry cannot resurrect or refund the clip/reward")
	r.start(0,73);r.foes.clear()
	var crate:Dictionary={};var barrel:Dictionary={}
	for obj:Dictionary in r.loot.objects:
		if obj.kind==Loot.CRATE: crate=obj
		if obj.kind==Loot.BARREL: barrel=obj
	check(not crate.is_empty() and not barrel.is_empty(),"runtime has real seeded destructibles")
	if not crate.is_empty() and not barrel.is_empty():
		view_at(area,crate,Vector2(-61,0));tap(area,area.hud_control_rect("attack"))
		check(crate.state=="spent" and crate.motion_at==r.elapsed,"attack starts crate animation at actual break")
		await paint(area,ink)
		check(ink.count("crate",0)==1 and ink.rewards==1,"real broken crate and one real payout")
		for i in range(60): r.advance(DT,0,false)
		view_at(area,barrel,Vector2(-61,0));tap(area,area.hud_control_rect("attack"))
		check(barrel.state=="live" and is_equal_approx(barrel.fuse,Loot.FUSE) and barrel.motion_at<0.0,"arm changes fuse, not detonation age")
		view_at(area,barrel,Vector2(-126,0))
		r.advance(Loot.FUSE-.03,0,false)
		check(barrel.state=="live" and barrel.motion_at<0.0,"no early blast or damage")
		await paint(area,ink)
		check(ink.count("barrel",0)==0 and ink.rewards==0,"warning has no old blasts or duplicate coins")
		r.advance(.03,0,false)
		check(barrel.state=="spent" and is_equal_approx(barrel.motion_at,r.elapsed),"official blast starts exactly at model fuse")
		await paint(area,ink)
		check(ink.count("barrel",0)==1 and ink.rewards==0,"barrel renders one blast, no monetary receipt")
	area.queue_free();await process_frame
	print("Expanded gallery and real game motion integration: ",checks," checks, ",errors," failures.")
	quit(0 if errors==0 else 1)

class Capture extends Motion:
	var plays: Array[Dictionary]=[]
	var rewards:=0
	func play(c:CanvasItem,kind:String,p:Vector2,t:float,sample_reward:=true) -> void:
		plays.append({"kind":kind,"age":t})
		super.play(c,kind,p,t,sample_reward)
	func reward(c:CanvasItem,p:Vector2,age:float) -> void:
		rewards+=1
		super.reward(c,p,age)
	func last_age(kind:String) -> float:
		for item in plays:
			if item.kind==kind: return item.age
		return -INF
	func count(kind:String,signed_age:int) -> int:
		var n:=0
		for item in plays:
			if item.kind==kind and signf(item.age)==signed_age: n+=1
		return n
