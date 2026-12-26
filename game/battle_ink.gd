extends RefCounted

const REGIONS := ["Равнина","Шахта","Ледяная пещера","Ночная равнина"]
const LIGHT := [Color("#ffdd93"),Color("#ffa768"),Color("#a1e9ff"),Color("#c1b6ff")]
var shake_left := 0.0
var freeze := 0.0
var recovery := 0.0
var entry := 0.0
const BOSS_INTRO_TIME := 1.25
var boss: Dictionary = {}
var boss_intro := 0.0
var boss_trail := 0.0
var introduced_bosses: Dictionary[int,bool] = {}

func enter() -> void:
	shake_left = 0
	freeze = 0
	recovery = 0
	entry = 1.65
	boss = {}
	boss_intro = 0.0
	boss_trail = 0.0
	introduced_bosses.clear()

func strike(heavy: bool) -> void:
	shake_left = maxf(shake_left,.17 if heavy else .09)
	if heavy and recovery<=0:
		freeze = .033
		recovery = .22

func hold(dt: float) -> bool:
	recovery = maxf(0,recovery-dt)
	if freeze<=0: return false
	freeze = maxf(0,freeze-dt)
	return true

func tick(dt: float) -> void:
	shake_left = maxf(0,shake_left-dt)
	entry = maxf(0,entry-dt)

func track_boss(r, visible: Rect2, dt: float) -> void:
	var nearest := INF
	var target: Dictionary = {}
	for foe in r.foes:
		if not foe.is_boss or foe.hp<=0.0 or foe.get("mirror",false): continue
		var distance := absf(foe.x-r.p.x)
		if foe.style=="archer_boss" and not r.phases.mirror.is_empty():
			distance=minf(distance,absf(r.phases.mirror.x-r.p.x))
		if distance>540.0 or absf(foe.y-r.p.y)>200.0: continue
		if foe.style=="archer_boss" and not r.world.crossing(r.stage).pit(): continue
		var body := Rect2(foe.x-20.0,foe.y-foe.h,40.0,foe.h)
		var split: bool = foe.style=="archer_boss" and not r.phases.mirror.is_empty()
		if not split and not visible.intersects(body): continue
		var score := distance+(550.0 if foe.mini_boss else 0.0)
		if score>=nearest: continue
		nearest = score
		target = foe
	if target.is_empty():
		boss = {}
		boss_intro = 0.0
		boss_trail = 0.0
		return
	var ratio := boss_ratio(target)
	var id: int = target.combat_id
	if boss.is_empty() or boss.combat_id!=id:
		boss_intro = 0.0
		boss_trail = ratio
		if not target.mini_boss and not introduced_bosses.has(id):
			introduced_bosses[id]=true
			boss_intro = BOSS_INTRO_TIME
	else:
		boss_intro = maxf(0.0,boss_intro-dt)
		boss_trail = maxf(ratio,move_toward(boss_trail,ratio,dt*.65))
	boss = target

func boss_ratio(foe: Dictionary) -> float:
	return clampf(float(foe.hp)/maxf(1.0,foe.max_hp),0.0,1.0)

func boss_title(v, center: Vector2, tint: Color) -> void:
	if boss_intro<=0.0 or entry>1.0: return
	var t := BOSS_INTRO_TIME-boss_intro
	var alpha := smoothstep(0,.18,t)*smoothstep(0,.38,boss_intro)
	var progress := smoothstep(0,.32,t)
	var y := 144.0-10.0*progress
	var mid := center+Vector2(480,y)
	v.Venom.glow(v,mid,500,78,Color("#081321"),.86*alpha)
	v.ui_heading(Rect2(mid-Vector2(202,22),Vector2(404,44)),boss.name,28,Color("#fff6e3",alpha))
	for side in [-1,1]:
		v.draw_line(mid+Vector2(side*16,24),mid+Vector2(side*(16+105*progress),24),Color(tint,alpha),1.6,true)

func offset(level: int) -> Vector2:
	if level==0 or shake_left<=0: return Vector2.ZERO
	var amount := pow(shake_left/.17,1.4)*(3.0 if level==1 else 6.5)
	return Vector2(sin(shake_left*158),cos(shake_left*113)*.72)*amount

func arrival(v) -> void:
	if entry<=0: return
	var t := 1.65-entry
	var tint: Color = LIGHT[v.model.stage]
	var alpha := smoothstep(0,.25,t)*smoothstep(0,.45,entry)
	var y := 167.0-10*smoothstep(0,.55,t)
	v.draw_rect(v.gutter.area,Color("#08131f",.78*(1-smoothstep(0,.48,t))))
	var mid := Vector2(480,y)
	v.Venom.glow(v,mid,740,174,Color("#081321"),.92*alpha)
	v.Venom.glow(v,mid,530,103,Color("#081321"),.76*alpha)
	v.ui_heading(Rect2(282,y-27,396,45),REGIONS[v.model.stage],30,Color("#fff6e3",alpha))
	for d in [-1,1]:
		var start := mid+Vector2(d*12,27)
		v.draw_line(start,start+Vector2(d*106*smoothstep(0,.48,t),0),Color(tint,alpha),1.5,true)
	v.draw_colored_polygon(PackedVector2Array([mid+Vector2(0,21),mid+Vector2(5,27),mid+Vector2(0,33),mid+Vector2(-5,27)]),Color(tint,alpha))

# Small particles move slowly relative to the far background.
static func air(v,bounds: Rect2) -> void:
	var r = v.model
	var t: float = r.elapsed
	var tint: Color = LIGHT[r.stage]
	var width := bounds.size.x+60
	var source := Vector2(bounds.get_center().x+width*.29-110*v.cam/r.width(),112)
	if r.stage==0 or r.stage==3:
		var sky: Color = Color("#ffce78") if r.stage==0 else Color("#ffa087")
		var glow := .21 if r.stage==0 else .13
		v.Venom.glow(v,source,390,310,sky,glow*(1.0-.65*v.Weather.strength(r.world.run_seed,r.stage,t)))
	# Beams behind the playing field, with drifting, feathered edges.
	for i in 5:
		var x := source.x+sin(t*.19+i*7.0)*14-i*47
		var w := 8+9*(i%3)
		var y := 120.0 if r.stage==0 or r.stage==3 else 40.0
		var drift := 130.0 if r.stage==0 else 65.0
		var top := Vector2(x,y)
		var end := Vector2(x-drift,428.0)
		var clear := Color(tint,0)
		var lit := Color(tint,.042+.016*sin(i+t*.42))
		for side in [-1,1]:
			v.draw_polygon(PackedVector2Array([top,top+Vector2(side*w,0),end+Vector2(side*w*3,0),end]),PackedColorArray([lit,clear,clear,clear]))
	for i in 21:
		var phase := i*13.47+posmod(r.world.run_seed,211)
		var x := bounds.position.x-30+fposmod(phase*29-v.cam*(.15+.04*(i%6))+t*(4+i%5),width)
		var y := 96+fposmod(phase*47-t*(5+i%8),330)
		var p := Vector2(x+9*sin(phase+t),y)
		var a := (.5+.5*sin(phase+t*1.6))*smoothstep(96,146,y)*smoothstep(0,50,426-y)
		v.draw_circle(p,4.0,Color(tint,.08*a))
		v.draw_circle(p,1.3,Color(tint,.72*a))

static func dissolve(v,fx: Dictionary,p: Vector2) -> void:
	var t := clampf(1.0-(fx.life-v.outcome.age)/.55,0,1)
	if t>=1 or v.outcome.ready(): return
	var c: Color = LIGHT[v.model.stage]
	var size: float = fx.size
	if t<.58:
		var ghost := p+Vector2(fx.dir*18*t,size*.5+size*.35*t*t)
		v.enemy_actor(fx.body,ghost,Color(1.45,1.32,1.12,1-smoothstep(.04,.58,t)))
	for i in range(24 if fx.body.is_boss else 12):
		var angle := i*2.39996
		var distance := size*(.36+.19*(i%4))
		var dir := Vector2(cos(angle),sin(angle))
		var here := p+dir*distance*(1-pow(1-t,3))+Vector2(fx.dir*18*t,-42*t+53*t*t)
		v.draw_line(here,here-dir*(2+10*(1-t)),Color(c,1-t),1.2+2*(1-t),true)

static func number(v,fx: Dictionary,p: Vector2,label: String,c: Color,positive: bool) -> void:
	var t := clampf(1.0-fx.life/(.76 if positive else .46),0,1)
	var big: bool = fx.get("critical",false) or fx.get("backstab",false)
	if fx.get("critical",false):
		label = "КРИТ  "+str(fx.amount)
		c = Color("#ffb755")
	elif fx.kind=="hurt": label = "−"+label
	var size := (21 if big else 17)+roundi(5*sin(minf(t*5,1.0)*PI))
	var alpha := 1-smoothstep(.58,1,t)
	var width: float = v.title_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var x := clampf(p.x-width*.5+fx.get("lane",0)*32.0,v.gutter.area.position.x+4,v.gutter.area.end.x-width-4)
	var at := Vector2(x,p.y-8-43*(1-pow(1-t,2))-(17 if big else 0)).round()
	v.draw_string_outline(v.title_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("#0c151f",alpha*.92))
	v.draw_string(v.title_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c,alpha))
