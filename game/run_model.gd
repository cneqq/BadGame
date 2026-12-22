extends RefCounted

const STATS = preload("res://game/stats.gd")
const FLOOR := 421.0
const WIDTH := 2280.0
# Physical bounds for the rocks, not just decoration.
const ROCKS := [Rect2(282,374,102,47), Rect2(634,353,125,68), Rect2(1056,368,113,53), Rect2(1461,345,133,76), Rect2(1864,371,109,50)]
const SKILLS := ["Азарт","Кровавая метка"]
const MANA_COST := [30.0,65.0]
const XP_STEP := [30,50,64]
const PLAYER_HALF := 19.0
const PLAYER_HEIGHT := 55.0

var state := "menu"
var p := Vector2(130,FLOOR)
var v := Vector2.ZERO
var face := 1
var grounded := true
var hp := 0.0
var max_hp := 0.0
var mana := 0.0
var max_mana := 0.0
var cooldowns: Array[float] = [0.0,0.0]
var skill_ranks: Array[int] = [1,1]
var hit_cd := 0.0
var attack_anim := 0.0
var immunity := 0.0
var slow := 0.0
var fury := 0.0
var elapsed := 0.0
var kills := 0
var level := 1
var xp := 0
var points := 0
var mana_flash := 0.0
var foes: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var marks: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func start() -> void:
	state = "combat"
	p = Vector2(130,FLOOR)
	v = Vector2.ZERO
	grounded = true
	face = 1
	max_hp = STATS.HERO.hp
	hp = max_hp
	max_mana = STATS.HERO.mana
	mana = max_mana
	cooldowns = [0.0,0.0]
	skill_ranks = [1,1]
	hit_cd = 0.0
	attack_anim = 0.0
	immunity = 0.0
	slow = 0.0
	fury = 0.0
	elapsed = 0.0
	kills = 0
	level = 1
	xp = 0
	points = 0
	mana_flash = 0.0
	rng.randomize()
	foes.clear()
	effects.clear()
	marks.clear()
	bolts.clear()
	for source in STATS.NEUTRALS:
		var e: Dictionary = source.duplicate()
		e.max_hp = e.hp
		e.max_mana = e.mana
		e.home = e.x
		e.cooldown = 0.4
		e.wind = 0.0
		e.charge_timer = 0.0
		e.flash = 0.0
		e.facing = -1
		e.aim = -1
		e.alert = false
		e.charge_hit = false
		foes.append(e)

func xp_target() -> int:
	if level > XP_STEP.size(): return 0
	return XP_STEP[level-1]

func gain_xp(amount: int) -> void:
	xp += amount
	var target := xp_target()
	while target > 0 and xp >= target:
		xp -= target
		level += 1
		points += 1
		target = xp_target()

func upgrade(i: int) -> void:
	if i < 0 or i >= skill_ranks.size() or points <= 0 or skill_ranks[i] >= 4: return
	skill_ranks[i] += 1
	points -= 1

func jump() -> void:
	if state == "combat" and grounded:
		v.y = -490.0
		grounded = false

func harm(e: Dictionary, amount: float) -> void:
	e.hp = maxf(0.0, e.hp-amount)
	e.flash = 0.17
	e.alert = true
	effects.append({"pos":Vector2(e.x,FLOOR-e.hover-35),"kind":"damage","life":0.46,"amount":roundi(amount)})

func take_hit(e: Dictionary) -> void:
	if immunity > 0 or state != "combat": return
	var damage := rng.randf_range(e.damage_min,e.damage_max)
	hp = maxf(0.0,hp-damage)
	immunity = 0.29
	effects.append({"pos":p-Vector2(0,83),"kind":"hurt","life":0.46,"amount":roundi(damage)})
	if e.style == "slam" and e.mana >= 40:
		e.mana -= 40
		slow = 0.78

func attack() -> void:
	if state != "combat" or hit_cd > 0.0: return
	attack_anim = 0.17
	hit_cd = 0.34 if fury > 0 else 0.56
	var aim := p - Vector2(0,35)
	for e in foes:
		var ahead: float = (e.x-p.x)*face
		if e.hp > 0 and ahead >= -25 and ahead <= 108 and absf(aim.y-(FLOOR-e.hover-30)) < 91:
			harm(e,rng.randf_range(STATS.HERO.damage_min,STATS.HERO.damage_max))

func ability(i: int) -> void:
	if state != "combat" or i < 0 or i >= cooldowns.size() or cooldowns[i] > 0.0: return
	if mana < MANA_COST[i]:
		mana_flash = 0.55
		return
	mana -= MANA_COST[i]
	var rank := skill_ranks[i]
	if i == 0:
		fury = 3.5+0.7*(rank-1)
		cooldowns[0] = 8.0
	else:
		var center := clampf(p.x+face*128,30.0,WIDTH-30.0)
		marks.append({"x":center,"timer":0.68,"life":0.68,"radius":122.0,"damage":75.0+25.0*(rank-1),"hit":false})
		cooldowns[1] = 7.0

func advance(dt: float, axis: float, striking: bool) -> void:
	if state != "combat": return
	elapsed += dt
	mana = minf(max_mana,mana+float(STATS.HERO.mana_regen)*dt)
	hp = minf(max_hp,hp+float(STATS.HERO.hp_regen)*dt)
	for prop in ["fury","hit_cd","attack_anim","immunity","slow","mana_flash"]:
		set(prop,maxf(0.0,get(prop)-dt))
	for i in range(cooldowns.size()): cooldowns[i] = maxf(0.0,cooldowns[i]-dt)
	move(dt,axis)
	if striking: attack()
	for i in range(marks.size()-1,-1,-1):
		var m := marks[i]
		m.timer -= dt
		if m.timer <= 0:
			if not m.hit:
				m.hit = true
				m.timer = 0.27
				for e in foes:
					if e.hp > 0 and absf(e.x-m.x) <= m.radius: harm(e,m.damage)
			else: marks.remove_at(i)
	for i in range(foes.size()-1,-1,-1):
		var e := foes[i]
		if e.hp <= 0:
			kills += 1
			gain_xp(e.xp)
			hp = minf(max_hp,hp+max_hp*0.058)
			effects.append({"pos":Vector2(e.x,FLOOR-e.hover-85),"kind":"xp","life":0.76,"amount":e.xp})
			foes.remove_at(i)
		else: update_foe(e,dt)
	for i in range(bolts.size()-1,-1,-1):
		var bolt := bolts[i]
		bolt.pos += bolt.vel*dt
		bolt.life -= dt
		if bolt.pos.distance_to(p-Vector2(0,30)) < 27:
			take_hit(bolt.source)
			bolts.remove_at(i)
		elif bolt.life <= 0 or bolt.pos.y > FLOOR: bolts.remove_at(i)
	for i in range(effects.size()-1,-1,-1):
		effects[i].life -= dt
		if effects[i].life <= 0: effects.remove_at(i)
	if hp <= 0: state = "lost"
	elif foes.is_empty(): state = "won"

func move(dt: float, axis: float) -> void:
	if absf(axis) > 0.05: face = 1 if axis > 0 else -1
	v.x = axis*260.0*(1.31 if fury > 0 else 1.0)*(0.65 if slow > 0 else 1.0)
	v.y += 1040.0*dt
	var old_x := p.x
	p.x = clampf(p.x+v.x*dt,PLAYER_HALF,WIDTH-PLAYER_HALF)
	# Body hits the sides of each rock, but can leave its upper surface normally.
	for r in ROCKS:
		if p.y > r.position.y + 0.05 and p.y-PLAYER_HEIGHT < r.end.y-0.05:
			if old_x+PLAYER_HALF <= r.position.x+0.05 and p.x+PLAYER_HALF > r.position.x:
				p.x = r.position.x-PLAYER_HALF
			elif old_x-PLAYER_HALF >= r.end.x-0.05 and p.x-PLAYER_HALF < r.end.x:
				p.x = r.end.x+PLAYER_HALF
	var old_y := p.y
	p.y += v.y*dt
	grounded = false
	var landing := FLOOR
	if v.y >= 0:
		for r in ROCKS:
			if p.x+PLAYER_HALF > r.position.x+0.02 and p.x-PLAYER_HALF < r.end.x-0.02 and old_y <= r.position.y+0.05 and p.y >= r.position.y:
				landing = minf(landing,r.position.y)
	if p.y >= landing:
		p.y = landing
		v.y = 0.0
		grounded = true

func foe_move(e: Dictionary, dx: float) -> void:
	var old: float = e.x
	e.x = clampf(old+dx,18.0,WIDTH-18.0)
	if e.hover > 0: return
	var side := 17.0
	for r in ROCKS:
		if old+side <= r.position.x+0.05 and e.x+side > r.position.x:
			e.x = r.position.x-side
		elif old-side >= r.end.x-0.05 and e.x-side < r.end.x:
			e.x = r.end.x+side

func update_foe(e: Dictionary, dt: float) -> void:
	var gap: float = p.x-e.x
	e.flash = maxf(0.0,e.flash-dt)
	e.cooldown = maxf(0.0,e.cooldown-dt)
	if absf(gap) <= e.range+85: e.alert = true
	if absf(p.x-e.home) > 360: e.alert = false
	if e.charge_timer > 0:
		e.charge_timer = maxf(0,e.charge_timer-dt)
		foe_move(e,e.aim*420.0*dt)
		if absf(e.x-p.x) < 33 and p.y > FLOOR-52 and not e.charge_hit:
			e.charge_hit = true
			take_hit(e)
		return
	if e.wind > 0:
		e.wind = maxf(0,e.wind-dt)
		if e.wind <= 0:
			match e.style:
				"bolt":
					var origin := Vector2(e.x,FLOOR-e.hover-26)
					bolts.append({"pos":origin,"vel":(p-Vector2(0,32)-origin).normalized()*340.0,"source":e,"life":0.96})
				"charge":
					e.charge_timer = 0.37
					e.charge_hit = false
				_:
					var fwd: float = gap*e.aim
					if fwd >= -18 and fwd < e.range+9 and p.y > FLOOR-(57 if e.style == "slam" else 45):
						take_hit(e)
			e.cooldown = e.recovery
		return
	var dest: float = p.x if e.alert else e.home
	if absf(dest-e.x) > 1: e.facing = 1 if dest > e.x else -1
	if e.alert and absf(gap) <= e.range and e.cooldown <= 0:
		e.wind = e.windup
		e.aim = e.facing
	elif absf(dest-e.x) > (e.range*0.78 if e.alert else 3.0):
		foe_move(e,e.facing*minf(absf(dest-e.x),e.speed*dt))
