extends SceneTree
const Run=preload("res://game/run_model.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:
		push_error(label)
		failures+=1

func _initialize()->void:
	for hero in 3:
		var r=Run.new(true)
		r.start(hero,411)
		for stage in 4:
			r.stage=stage
			r.enter_stage()
			var route=r.world.crossing(stage)
			var left:float=route.left
			if stage==0:
				check(r.foes.filter(func(e):return route.inside(e.x)).size()==4,"ambush")
			if stage>0:
				var boss=r.foes.filter(func(e):return e.is_boss and not e.mini_boss)[0]
				r.foes.clear()
				r.foes.append(boss)
				r.p=Vector2(boss.x-180,421)
				boss.alert=true
				r.elapsed+=4
				r.elites.step(r)
				r.elapsed+=.71
				r.elites.step(r)
				check(r.foes.size()==2,"summon stage "+str(stage))
				if r.foes.size()==2:
					var add=r.foes.back()
					check(add.elite_add and not add.is_boss and add.gold==0 and add.xp==0,"summon identity")
				if stage==3:
					r.p.x=boss.x-350
					boss.cooldown=0
					boss.boss_mode="chain"
					boss.aim_point=r.p
					Run.Night.release(r,boss)
					boss.hook_phase=""
					boss.cooldown=0
					boss.boss_cast_timer=0
					var prior:float=boss.x
					Run.Night.tick(r,boss,.05)
					check(boss.x<prior and boss.wind==0,"butcher closes distance")
				boss.hp=0
				r.elites.step(r)
				check(r.foes.size()==1,"minion cleanup")
			r.foes.clear()
			r.p=Vector2(left-56,421)
			r.grounded=true
			r.v=Vector2.ZERO
			if route.bridge():
				check(r.world_action()=="bridge","lever")
				check(r.floor_y_at(left+50)>800,"open abyss")
				r.p=Vector2(left+55,530)
				route.constrain(r,left+50)
				check(r.p.x<left and r.interact_world() and not r.interact_world(),"recover then open once")
				check(r.floor_y_at(left+60)==421,"bridge collision")
			elif stage==2: check(r.floor_y_at(left+70)==421,"hidden ice")
			var deepest:=0.0
			for i in 270:
				r.advance(1.0/60,1,false)
				deepest=maxf(deepest,r.p.y)
				if r.p.x>left+460: break
			check(r.p.x>left+450 and r.p.y==421,"exit "+str([hero,stage,r.p]))
			if not route.bridge(): check(deepest>560,"fall "+str(stage))
			if stage==1:
				r.immunity=0
				var before:float=r.hp
				route.next_rock=0
				route.step(r,.01)
				route.step(r,.74)
				check(before==r.hp,"warning")
				route.step(r,.42)
				check(before>r.hp,"impact")
	print("Crossing failures ",failures)
	quit(1 if failures else 0)
