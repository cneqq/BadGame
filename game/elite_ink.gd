extends RefCounted
## Compact threat/ability visuals; colors plus distinct shapes for mobile.
const Rule:=preload("res://game/elite_creeps.gd")
const DRAIN:=preload("res://assets/effects/creeps/drain.png")
const BLAST:=preload("res://assets/effects/creeps/blast.png")
const SHIELD:=preload("res://assets/effects/creeps/barrier.png")
const RAGE:=preload("res://assets/effects/creeps/rage.png")
const SUMMON:=preload("res://assets/effects/creeps/summon.png")
const ART:={"vampire":DRAIN,"blast":BLAST,"shield":SHIELD,"rage":RAGE,"summon":SUMMON}
const COLOR:={"vampire":Color("#ff96b4"),"blast":Color("#ffb576"),"shield":Color("#89e4ff"),"rage":Color("#ff8b79"),"summon":Color("#dfaaff")}
const PLATE:=Color("#1a1b30")

static func shown(e:Dictionary)->bool: return not Rule.kind(e).is_empty()
static func tone(e:Dictionary)->Color: return COLOR.get(Rule.kind(e),Color.WHITE)

static func label(e:Dictionary)->String:
	var affix:=Rule.kind(e)
	return "%s   %d" %[Rule.LABEL[affix],ceili(e.hp)] if not affix.is_empty() else e.name

static func _art(view:CanvasItem,tex:Texture2D,point:Vector2,width:float,alpha:float,flatten:float=1.0)->void:
	var size:=Vector2(width,width*float(tex.get_height())/tex.get_width()*flatten)
	view.draw_texture_rect(tex,Rect2(point-size*.5,size),false,Color(1.0,1.0,1.0,alpha))

static func badge(view:CanvasItem,e:Dictionary,point:Vector2)->void:
	var affix:=Rule.kind(e)
	if affix.is_empty(): return
	var ink:Color=COLOR[affix]
	var gem:=PackedVector2Array([point+Vector2(0,-11),point+Vector2(11,0),point+Vector2(0,11),point+Vector2(-11,0),point+Vector2(0,-11)])
	view.draw_colored_polygon(gem.slice(0,4),PLATE)
	view.draw_polyline(gem,Color(ink,.93),1.25,true)
	_art(view,ART[affix],point,15.,.96)

static func body(view:CanvasItem,e:Dictionary,foot:Vector2,h:float,clock:float,lift:float)->void:
	if e.get("elite_add",false):
		# Dim purple aura marks disposable helpers, but doesn't camouflage
		# their feet, attacks, or ordinary enemy hit flash.
		view.draw_set_transform(foot+Vector2(0,lift),0.0,Vector2(1.0,.22))
		view.draw_arc(Vector2.ZERO,18.0,0.0,TAU,20,Color(COLOR["summon"],.62),1.5,true)
		view.draw_set_transform(Vector2(0,lift))
		return
	var affix:=Rule.kind(e)
	if affix.is_empty(): return
	if Rule.shield(e,clock):
		_art(view,SHIELD,foot-Vector2(0,h*.48),h*1.03,.47+.10*sin(clock*7.0))
	if Rule.raging(e):
		var pulse:=.5+.5*sin(clock*7.6)
		_art(view,RAGE,foot+Vector2(-19.0*e.facing,-h*.55),h*.66,.27+.23*pulse)
	var left:=float(e.get("elite_drain_fx",0.0))-clock
	if affix=="vampire" and left>0.0:
		_art(view,DRAIN,foot+Vector2(17,-h-10.0+25.0*left),28.0,.94*clampf(left/.20,0.,1.))

static func field(view:CanvasItem,elite_rules,clock:float,cam:float)->void:
	for b:Dictionary in elite_rules.blasts:
		var at:Vector2=b.at-Vector2(cam,0)
		if at.x < -160.0 or at.x > 1120.0: continue
		var left:float=b.due-clock
		if left>0.0:
			var t:=clampf(1.0-left/Rule.BLAST_WARNING,0.0,1.0)
			var danger:Color=COLOR["blast"]
			view.draw_circle(at,Rule.BLAST_RADIUS,Color(danger,.050+.08*t),true,-1,true)
			view.draw_arc(at,Rule.BLAST_RADIUS,0.0,TAU,48,Color(danger,.70+.28*t),2.0,true)
			if t>.006:
				view.draw_arc(at,Rule.BLAST_RADIUS-4.0,-PI*.5,-PI*.5+TAU*t,maxi(3,ceili(42*t)),Color("#ffe3a2"),2.6,true)
			_art(view,BLAST,at,26.0,.66+.30*t)
		else:
			var t:=clampf(-left/Rule.BLAST_AFTER,0.0,1.0)
			_art(view,BLAST,at,lerpf(105.0,173.0,t),1.0-t)
	for cue:Dictionary in elite_rules.summons.values():
		var at:Vector2=cue.at-Vector2(cam,0)
		if at.x < -95.0 or at.x > 1055.0: continue
		var t:=clampf(1.0-(float(cue.due)-clock)/Rule.SUMMON_WARNING,0.0,1.0)
		_art(view,SUMMON,at-Vector2(0,14.0),lerpf(38.0,70.0,t),.32+.51*t,.68)
