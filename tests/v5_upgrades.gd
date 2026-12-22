extends SceneTree
# Automated skill progression through the production Arena and run reward path.
const Run=preload("res://game/run_model.gd")
const STEP:=1.0/60
var checks:=0
var errs:=PackedStringArray()

func _initialize() -> void: call_deferred("exercise")

func check(v:bool,label:String) -> void:
	checks+=1
	if not v:
		errs.append(label)
		push_error(label)

func tap(view, spot:Vector2, finger:int=1) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=finger
	event.position=view.get_global_transform_with_canvas()*spot
	event.pressed=true
	view._input(event)
	event.pressed=false
	view._input(event)

func key(view,code:Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	view._input(event)

func exercise() -> void:
	var view=load("res://game/arena.tscn").instantiate()
	root.add_child(view)
	view.soundscape.set_muted(true)
	view.set_physics_process(false)
	view.hero_unlocks.archer_unlocked=true
	view.hero_unlocks.butcher_unlocked=true
	await process_frame
	for h in 3:
		view.menu()
		tap(view,view.home_art.action_rect(0).get_center())
		tap(view,view.HERO_PICK[h].get_center())
		tap(view,view.GUIDEBACK.get_center())
		var r=view.model
		check(r.state=="combat" and r.hero==h and r.xp==0 and r.level==1 and r.skill_ranks==[1,1],"Fresh hero starts in real combat with two rank-I skills")
		check(not r.has_method("upgrade") and not view.HUD_ACTIONS.has("upgrade"),"Legacy manual actions are absent")
		var level_cues:Array[String]=[]
		var capture:=func(cue:String)->void:
			if cue=="level_up": level_cues.append(cue)
		r.audio_cue.connect(capture)
		r.gain_xp(-9)
		r.gain_xp(r.xp_target()-1)
		check(r.level==1 and r.xp==Run.XP_STEP[0]-1 and level_cues.is_empty(),"No early level or cue before the XP threshold")
		var e:Dictionary=r.foes[0]
		e.xp=1
		r.harm(e,99999.0)
		var prev:float=r.elapsed
		view._physics_process(STEP)
		check(r.level==2 and r.skill_ranks==[2,2] and r.xp==0 and level_cues.size()==1,"An exact-threshold real enemy reward ranks up both abilities")
		var former:Vector2=Vector2(915,87)+view.hud_right_offset()
		tap(view,former)
		key(view,KEY_U)
		view._physics_process(STEP)
		check(view.overlay=="" and r.elapsed>prev+STEP and r.skill_ranks==[2,2],"Normal time continues; old touch and keyboard targets stay inactive")
		tap(view,view.hud_control_rect("fury").get_center())
		check(r.cooldowns[0]>0.0,"Ranked skill still casts through the real touch action")
		var cooldown:float=r.cooldowns[0]
		var spent:float=r.mana
		r.gain_xp(Run.XP_STEP[1]+Run.XP_STEP[2]+7)
		check(r.level==4 and r.skill_ranks==[4,4] and r.xp==7 and level_cues.size()==3,"A single multi-level award applies each rank and preserves leftover XP")
		check(r.cooldowns[0]==cooldown and r.mana==spent and view.overlay=="","Level-up does not refill mana, reset a cooldown, or pause")
		tap(view,view.hud_control_rect("fury").get_center())
		check(r.cooldowns[0]==cooldown and r.mana==spent,"Unchanged cooldown still rejects a repeat touch")
		r.gain_xp(Run.XP_STEP[3]+Run.XP_STEP[4]-r.xp)
		check(r.level==6 and r.skill_ranks==[6,6] and r.xp==0,"Both ordinary abilities hit their existing cap at hero level VI")
		r.gain_xp(999999)
		check(r.xp_target()==0 and r.xp==0 and r.level==Run.XP_STEP.size()+1 and r.skill_ranks==[6,6],"Hero XP levels continue beyond cap, with no overflow")
		r.audio_cue.disconnect(capture)
		view.queue_redraw()
		await process_frame
		view.begin(h)
		check(r.state=="preparing" and r.skill_ranks==[1,1] and r.level==1 and r.xp==0,"New run resets both ranks and earned XP")
	view.queue_free()
	await process_frame
	print("Automatic combat ranks: %d checks, %d failures." %[checks,errs.size()])
	quit(0 if errs.is_empty() else 1)
