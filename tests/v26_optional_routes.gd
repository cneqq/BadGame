extends SceneTree
# Cross-feature check: leave the regular population alive, then go through all
# authentic model state transitions. Damage is injected to isolate handoff
# logic from balance; other fixtures exercise the traditional full fights.
const Run=preload("res://game/run_model.gd")
const STEP:=1.0/60.0
var checks:=0
var failed:=PackedStringArray()

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failed.append(what)
		if failed.size()<25: push_error(what)

func scenario(hero:int, seed_value:int)->void:
	var r=Run.new()
	r.prepare_run(hero,seed_value)
	var has_draft:bool=r.has_method("has_passive_draft")
	ck(not has_draft or not r.has_passive_draft(),"no passive before first run")
	ck(r.buy("edge") and r.begin_prepared_stage(),"first shop works")
	var chosen:Array[String]=[]
	for st in range(4):
		ck(r.stage==st and r.state=="combat","entered intended stage")
		var boss:Dictionary={}
		var count:=0
		for e in r.foes:
			if e.get("is_boss",false) and not e.get("mini_boss",false): boss=e; count+=1
		ck(count==(0 if st==0 else 1),"no Plains boss, one mandatory boss in later stages")
		r.p=Vector2(r.gate_x(),Run.FLOOR)
		var initial_foes:int=r.foes.size()
		if st==0:
			ck(r.gate_open() and r.kills==0,"Plains portal is open with all creatures alive")
		else:
			if boss.is_empty(): return
			ck(not r.gate_open() and not r.enter_gate(),"cannot pass before boss")
			var old_gold:int=r.shop.gold
			r.immunity=5.0
			r.harm(boss,boss.hp+100000.0,false)
			r.advance(STEP,0,false)
			ck(r.foes.size()==initial_foes-1 and r.foes.size()>0,"ordinary creeps remain")
			ck(r.kills==1 and r.shop.gold>old_gold,"boss has a real single kill reward")
		if st==3:
			ck(r.state=="won" and r.final_boss_defeated and not r.gate_open(),"Pudge defeat wins with optional foes alive")
			ck(not has_draft or not r.has_passive_draft(),"no fourth passive past the ending")
			break
		ck(r.state=="combat" and r.gate_open(),"portal opens without automatic transfer")
		r.p=Vector2(130,Run.FLOOR)
		ck(not r.enter_gate(),"remote portal cannot be used")
		r.p=Vector2(r.gate_x(),Run.FLOOR)
		ck(r.enter_gate(),"portal uses boss defeat instead of clear")
		ck(r.pending_stage==st+1 and not r.enter_gate(),"one portal request only")
		if has_draft:
			var opts:Array=r.passive_draft_options()
			ck(r.has_passive_draft() and opts.size()==3,"each transition offers exactly three options")
			ck(r.passive_draft_options()==opts,"offering is stable")
			ck(not r.begin_prepared_stage() and not r.buy("health_potion"),"must pick before next encounter/shop")
			var seen:Dictionary={}
			for card in opts:
				var id:String=card.id
				ck(not chosen.has(id) and not seen.has(id),"no duplicate or already acquired passive")
				seen[id]=true
			if opts.is_empty(): return
			var id:String=opts[0].id
			ck(r.choose_passive(id) and not r.choose_passive(id),"one selection only")
			chosen.append(id)
			ck(r.passives.active_info().size()==chosen.size(),"earlier passives remain active")
		if st>0: ck(r.buy("health_potion") or r.shop.stack_count(0)==3,"boss route supports consumable at shop")
		ck(r.begin_prepared_stage(),"continues after portal/shop")
	r.prepare_run(hero,seed_value)
	ck(not has_draft or r.passives.active_info().is_empty(),"run restart clears choices")

func _initialize()->void:
	for h in range(3):
		for sd in [17,59,1337]: scenario(h,sd)
	print("Boss-only campaign and draft flow matrix: %d checks, %d failures." % [checks,failed.size()])
	quit(0 if failed.is_empty() else 1)
