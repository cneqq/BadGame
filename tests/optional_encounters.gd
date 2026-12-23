extends SceneTree
# Extra ground encounters do not replace the authored terrain or original
# creep sets; validate layouts and boss flags over many independent maps.
const Run=preload("res://game/run_model.gd")
const CreepInk=preload("res://game/creep_ink.gd")
const STEP:=1.0/60.
var fails:Array[String]=[]
var checks:=0

func ck(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		fails.append(what)
		if fails.size()<=12: push_error(what)

func layouts()->void:
	var w=Run.World.new()
	for seed_value in range(256):
		w.generate(seed_value)
		for st in range(4):
			var foes:Array=w.enemies(st)
			ck(foes.size()==[16,13,9,7][st],"Existing early optional encounters and the four new plains ambushers")
			if st==0:
				var pit=w.crossing(st)
				for foe:Array in foes.slice(12):
					ck(pit.inside(foe[1]) and foe[2]==pit.height(foe[1]) and foe[5],"New optional ambushers are grounded inside the plains pit")
			if st>1: continue
			for i in range(9): ck(foes[i][0]==Run.World.SPECIES[st][i],"Baseline nine species/order unchanged")
			for i in range(9,12):
				var extra:Array=foes[i]
				var y:float=extra[2]
				var pad:float=79.0 if i==11 else 32.0
				ck(extra[0]==(Run.World.EARLY_EXTRA_SPECIES[st][i-9] if i<11 else Run.World.EARLY_MINIBOSSES[st]),"Each additional slot uses the biome's planned ordinary or miniboss species")
				ck(y==w.floor_y_at(st,extra[1]) and extra[1]>(Run.World.Forest.ROOMS_FROM if st==0 else Run.World.Cave.ROOMS_FROM) and extra[1]<w.gate_x(st)-100.0,"Extra foes are beyond the quiet biome opening and clear of the portal")
				var bounds:=Rect2(extra[1]-pad,y-63.0,pad*2,63.0)
				for block in w.rocks(st)+w.scaffolds(st): ck(not bounds.intersects(block),"An added encounter does not spawn inside rock or low platforms")
				for k in range(9):
					var base:Array=foes[k]
					var gap:float=170.0 if i==11 else 108.0
					ck(absf(extra[1]-base[1])>=gap or absf(y-base[2])>=66.0,"Original enemy won't stack with the optional encounter")
			if st==1: ck(foes.back()[0]==Run.World.CAVE_BOSS_SPECIES and foes.back()[1]-foes[11][1]>220.0,"Mole mini-boss is not the Seeker or in his court")

func optionals()->void:
	for st in range(2):
		for h in range(3):
			var r=Run.new()
			r.start(h,73)
			r.stage=st
			r.enter_stage()
			var boss:Dictionary=r.foes[11]
			ck(boss.mini_boss and boss.is_boss and CreepInk.ground(boss),"Miniboss explicitly uses grounded original art; generic boss and elite processing remain separate")
			var loot:int=r.shop.gold
			var level:int=r.level
			var xp:int=r.xp
			var open:bool=r.gate_open()
			r.harm(boss,boss.max_hp+10.0)
			r.advance(STEP,0.0,false)
			ck(r.gate_open()==open and not r.mine_boss_defeated and not r.boss_defeated and not r.final_boss_defeated,"No optional miniature unlocks a required portal or hero")
			ck(r.shop.gold==loot+int(boss.gold) and (r.xp>xp or r.level>level),"Optional miniboss still pays the earned reward")
			ck(r.kills==1 and r.hp>0.0 and r.state=="combat","Leaving the optional encounter never forces a transition")

func no_cross_room_aggro()->void:
	for st in range(2):
		var r=Run.new()
		r.start(1,73)
		r.stage=st
		r.enter_stage()
		for i in range(9,12):
			var e:Dictionary=r.foes[i]
			r.p=Vector2(e.x-170.0,r.FLOOR)
			r.advance(STEP,0.0,false)
			ck(e.optional_spawn and not e.alert,"An optional addition is not drawn into a fight 170 px away")
			r.harm(e,1.0)
			r.advance(STEP,0.0,false)
			ck(e.alert,"An optional addition reacts if a ranged player strikes it from farther away")

func _initialize()->void:
	layouts()
	optionals()
	no_cross_room_aggro()
	print("Optional ram/mole and extra regulars: %d checks, %d failures." %[checks,fails.size()])
	quit(0 if fails.is_empty() else 1)
