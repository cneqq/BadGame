extends SceneTree
# Covers selection/unlock/migration through the normal, touch-driven arena.
const Unlocks=preload("res://game/hero_unlocks.gd")
const Run=preload("res://game/run_model.gd")
var n:=0
var broken:=PackedStringArray()
func _initialize()->void: call_deferred("exercise")
func ck(ok:bool,label:String)->void:
	n+=1
	if not ok:
		broken.append(label)
		push_error(label)
func tap(a,r:Rect2)->void:
	var e:=InputEventScreenTouch.new()
	e.index=1
	e.position=a.get_global_transform_with_canvas()*r.get_center()
	e.pressed=true;a._input(e)
	e.pressed=false;a._input(e)
func key(a,code:int)->void:
	var e:=InputEventKey.new()
	e.keycode=code;e.pressed=true;a._input(e)
func exercise()->void:
	var a=load("res://game/arena.tscn").instantiate()
	root.add_child(a)
	a.set_physics_process(false)
	a.soundscape.set_muted(true)
	var u=a.hero_unlocks
	u.save_path="user://v18_test_unlocks_%d.cfg"%OS.get_process_id()
	var absolute:=ProjectSettings.globalize_path(str(u.save_path))
	var cfg:=ConfigFile.new()
	u.load_saved()
	ck(u.available(0) and not u.available(1) and not u.available(2),"fresh roster only has Hunter")
	cfg.set_value("profile","version",1)
	cfg.set_value("heroes","frost_archer",true)
	cfg.set_value("other","keep",45)
	ck(cfg.save(u.save_path)==OK,"fixture writes v1 Drow file")
	u.load_saved()
	ck(u.available(1) and not u.available(2) and not u.available(3),"v1 Drow-only save migrates locked Butcher")
	var r=a.model
	ck(not u.record_night_victory(r),"unrelated menu state cannot unlock boss")
	# Guide should be accessible to everyone, even before unlocking a hero.
	tap(a,a.home_art.action_rect(2));tap(a,a.GUIDE_HERO[2])
	ck(a.overlay=="guide" and a.guide_focus==2,"locked hero moves viewable in guide")
	for i in range(3):
		tap(a,a.GUIDE_HERO[i])
		var descriptions:Array=a.guide_descriptions(i)
		for lines in descriptions:
			for line in lines:
				ck(a.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=374,"guide line fits 410px panel: "+line)
	key(a,KEY_1);ck(a.guide_focus==0,"keyboard guide selection")
	tap(a,a.GUIDEBACK)
	tap(a,a.home_art.action_rect(0))
	tap(a,a.HERO_PICK[2])
	ck(a.overlay=="heroes" and r.state=="menu" and a.hero_focus==2,"locked Butcher card cannot begin")
	key(a,KEY_ENTER)
	ck(a.overlay=="heroes" and r.state=="menu","locked keyboard choice cannot begin")
	key(a,KEY_LEFT);ck(a.hero_focus==1,"left moves one hero")
	key(a,KEY_RIGHT);ck(a.hero_focus==2,"right moves back to third hero")
	tap(a,a.HERO_PICK[0]);tap(a,a.GUIDEBACK)
	ck(r.state=="combat" and r.hero==0,"touch starts Hunter")
	r.stage=3
	r.enter_stage()
	ck(not u.record_night_victory(r),"entering night alone does not unlock")
	var boss:Dictionary=r.foes[-1]
	ck(boss.style=="night_butcher","actual night boss")
	r.harm(boss,boss.max_hp+100.0)
	a._physics_process(1.0/60)
	ck(r.final_boss_defeated and r.state=="won" and not r.foes.is_empty() and u.butcher_unlocked and a.newest_unlock==2,"final boss kill grants hero without defeating ordinary enemies")
	var fresh=Unlocks.new();fresh.save_path=u.save_path;fresh.load_saved()
	ck(fresh.available(1) and fresh.available(2),"both heroes persist immediately after kill")
	cfg=ConfigFile.new();ck(cfg.load(u.save_path)==OK and cfg.get_value("other","keep")==45,"migration preserves unrelated entries")
	ck(r.state=="won" and a.hero_unlocked_notice,"real result routes to new hero")
	a._process(.34)
	tap(a,a.outcome_button_rect(1))
	ck(a.overlay=="heroes" and a.hero_focus==2,"victory replay focuses Butcher")
	tap(a,a.HERO_PICK[2])
	ck(r.state=="preparing" and r.hero==2,"third card opens Butcher pre-level shop")
	tap(a,a.GUIDEBACK)
	ck(r.state=="combat" and r.hero_name()=="Мясник","HUD/normal loading selects playable Butcher")
	ck(r.skill_name(0)=="Цепной хук" and r.skill_name(1)=="Тяжёлый рассекатель","gameplay and guide use same skills")
	ck(a.font.get_string_size(r.short_skill(1),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x < a.CONTROLS.mark.size.x-6,"HUD fits short name")
	var hook_before:float=r.butcher_hook_damage(r.skill_ranks[0])
	var cleave_before:float=r.butcher_cleave_damage(r.skill_ranks[1])
	r.gain_xp(r.xp_target())
	ck(r.butcher_hook_damage(r.skill_ranks[0])>hook_before and r.butcher_cleave_damage(r.skill_ranks[1])>cleave_before,"Both Butcher skills gain damage automatically")
	DirAccess.remove_absolute(absolute)
	print("V18 Butcher roster: ",n," checks; ",broken.size()," failed: ",broken)
	quit(0 if broken.is_empty() else 1)
