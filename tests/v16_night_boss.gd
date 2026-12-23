extends SceneTree
# Integration checks use fixed room streams and real Run movement/collisions.
const Run=preload("res://game/run_model.gd")
const STEP:=1.0/60.0
var bad:Array[String]=[]
var checks:=0
func check(ok:bool,desc:String)->void:
	checks+=1
	if not ok:
		if bad.size()<16: push_error(desc)
		bad.append(desc)

func night(hero:int=0):
	var r=Run.new()
	r.start(hero,73)
	r.stage=3
	r.enter_stage()
	return r

func put(r,e:Dictionary,distance:float)->void:
	r.p=Vector2(e.x-distance,e.y)
	r.v=Vector2.ZERO
	r.grounded=true
	r.hp=r.max_hp
	e.cooldown=0.0
	r.foes.assign([e])

func advance_run(r,count:int)->void:
	for i in range(count): r.advance(STEP,0,false)

func positions(w)->String:
	return var_to_str([w.chunks(3),w.enemies(3),w.rocks(3),w.ladders(3),w.props(3),w.gate_x(3)])

func support_id(w, point:Vector2)->int:
	if is_equal_approx(point.y,w.floor_y_at(3,point.x)): return 0
	var decks:Array=w.scaffolds(3)
	for i in decks.size():
		var d:Rect2=decks[i]
		if is_equal_approx(d.position.y,point.y) and point.x>=d.position.x and point.x<=d.end.x:
			return i+1
	return -1

func reachable_deck(w, feet:Vector2)->bool:
	var target:=support_id(w,feet)
	if target<=0: return false
	var edges:Dictionary={}
	for i in range(w.scaffolds(3).size()+1): edges[i]=[]
	for rail:Rect2 in w.ladders(3):
		var x:=rail.get_center().x
		var lo:=support_id(w,Vector2(x,rail.end.y))
		var hi:=support_id(w,Vector2(x,rail.position.y))
		if lo>=0 and hi>0 and lo!=hi:
			edges[lo].append(hi)
			edges[hi].append(lo)
	var visited:Dictionary={0:true}
	var pending:Array=[0]
	while not pending.is_empty():
		var id:int=pending.pop_back()
		for next:int in edges[id]:
			if visited.has(next): continue
			visited[next]=true
			pending.append(next)
	return visited.has(target)

func maps()->void:
	var r=night()
	var variants:={}
	for seed_value in range(64):
		r.world.generate(seed_value)
		var snap:=positions(r.world)
		r.world.generate(seed_value)
		check(positions(r.world)==snap,"Night map reproduces for same seed")
		variants[snap]=true
		var foes:Array=r.world.enemies(3)
		var boss:Array=foes.back()
		check(foes.size()==7 and boss[0]==6 and boss[2]==Run.FLOOR,"Night has six neutrals and one boss")
		var clear_start:float=boss[1]-470.0
		var joins:Array=r.world.scaffolds(3)+r.world.rocks(3)+r.world.ladders(3)
		for obstacle in joins: check(obstacle.end.x<clear_start,"Boss has a flat unobstructed area")
		for enemy in foes:
			for rock in r.world.rocks(3):
				var body:=Rect2(Vector2(enemy[1]-18.0,enemy[2]-55.0),Vector2(36.0,54.0))
				check(not body.intersects(rock),"No spawn inside rock")
			if enemy[2]<Run.FLOOR:
				check(reachable_deck(r.world,Vector2(enemy[1],enemy[2])),"Elevated neutral reachable from the ground, including connected multi-tier routes")
	check(variants.size()>48,"Different seeds yield different night routes")

func duel(hero:int)->void:
	var r=night(hero)
	var e:Dictionary=r.foes[-1]
	put(r,e,264.0)
	r.advance(STEP,0,false)
	check(e.wind>0 and e.boss_mode=="chain","Chain has a warning at long range")
	var fixed:Vector2=e.aim_point
	advance_run(r,18)
	check(e.aim_point==fixed and r.hp==r.max_hp,"Windup target locks, windup deals no damage")
	var before:Vector2=r.p
	advance_run(r,74)
	check(r.p.x>before.x+50 and r.p.x<e.x-42.0 and r.hp<r.max_hp,"Undodged chain pulls and deals damage")
	r=night(hero);e=r.foes[-1];put(r,e,252.0);r.advance(STEP,0,false)
	var seen:=false
	for i in range(108):
		if not r.bolts.is_empty() and not seen and absf(r.bolts[0].pos.x-r.p.x)<111:
			seen=true;r.jump()
		r.advance(STEP,0,false)
	check(seen and r.hp==r.max_hp and absf(r.p.x-(e.home-252.0))<1.0,"Both heroes can clear chain without damage or pull by jumping")
	r=night(hero);e=r.foes[-1];put(r,e,68.0);e.boss_cast_count=2
	r.advance(STEP,0,false)
	check(e.wind>0 and e.boss_mode=="slam","Close slam has warning before damaging")
	while e.wind>0.22: r.advance(STEP,0,false)
	r.jump();advance_run(r,22)
	check(r.hp==r.max_hp and e.boss_cast=="slam" and e.cooldown>1.0,"Jump clears the ground slam and there is a recovery window")
	r=night(hero);e=r.foes[-1]
	# The live route opens this bridge before reaching the boss. Never
	# mistake the closed-bridge fall penalty for damage from a dodged mist.
	var bridge=r.world.crossing(3)
	r.p=Vector2(bridge.left-56.0,Run.FLOOR)
	check(r.interact_world() and bridge.opened==0.0,"Normal route opens the retreat bridge before the mist test")
	put(r,e,60.0);e.boss_cast_count=4;r.advance(STEP,0,false)
	check(e.boss_mode=="mist" and e.wind>=.9,"Cloud has a distinct warning")
	for i in range(175): r.advance(STEP,-1,false)
	check(r.hp==r.max_hp and e.boss_cast_count==5,"Walking out of the cloud during the warning avoids it")
	r=night(hero);e=r.foes[-1];put(r,e,52.0);e.boss_cast_count=4;r.advance(STEP,0,false);advance_run(r,91)
	check(r.hp<r.max_hp and e.mist_life>0,"Staying in the active cloud deals damage")
	r=night(hero);var other:Dictionary=r.foes[0];e=r.foes[-1];r.foes.assign([other,e]);r.harm(e,99999);r.advance(STEP,0,false)
	check(r.final_boss_defeated and r.state=="won" and not r.gate_open(),"Defeating the final boss wins while the last ordinary creep is alive")
	check(r.foes.has(other) and not r.boss_defeated,"Final victory records no optional kill and never sets Drow flag")
	r=night(hero);r.foes.clear();r.advance(STEP,0,false)
	check(r.state=="combat" and not r.final_boss_defeated,"Removing actor list cannot fake a final win")
	r.stage=2;r.enter_stage();r.world.crossing(2).broken=0;r._refresh_combat_geometry();r.foes.clear();r.p=Vector2(r.gate_x(),r.floor_y_at(r.gate_x()));r.advance(STEP,0,false)
	check(not r.enter_gate() and not r.gate_open(),"Clearing actor list without Drow defeat cannot skip to night")

func _initialize()->void:
	maps()
	duel(0);duel(1)
	print("V16 night: ",checks," checks, ",bad.size()," failed: ",bad.slice(0,6))
	quit(0 if bad.is_empty() else 1)
