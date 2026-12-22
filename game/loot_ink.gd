extends RefCounted
## Original artwork from the expansion pack. Foot coordinates use the visible
## alpha cutoff rather than the bottom of the padded PNG, and stay constant
## when the lid opens or the sprite is replaced by debris.
const Loot := preload("res://game/loot_props.gd")
const CHESTS := [
	[preload("res://assets/expansion/loot/chest_closed.png"),preload("res://assets/expansion/loot/chest_open.png"),267],
	[preload("res://assets/expansion/loot/rare_closed.png"),preload("res://assets/expansion/loot/rare_open.png"),272],
	[preload("res://assets/expansion/loot/epic_closed.png"),preload("res://assets/expansion/loot/epic_open.png"),294],
]
const CRATE := preload("res://assets/expansion/loot/crate.png")
const WOOD := preload("res://assets/expansion/loot/crate_broken.png")
const BARREL := preload("res://assets/expansion/loot/barrel.png")
const STAVES := preload("res://assets/expansion/loot/barrel_broken.png")
const COINS := preload("res://assets/expansion/loot/coins.png")
const BLAST := preload("res://assets/expansion/combat/blast.png")
const EMBER := Color("#f57549")

static func sprite(v,art:Texture2D,foot:Vector2,width:float,source_base:float,tint:=Color.WHITE) -> void:
	var scale:=width/art.get_width()
	var size:=art.get_size()*scale
	v.draw_texture_rect(art,Rect2(foot-Vector2(width*.5,source_base*scale-1.0),size),false,tint)

static func objects(v) -> void:
	for obj: Dictionary in v.model.loot.objects:
		var pos: Vector2=obj.foot-Vector2(v.cam,0)
		if pos.x < -Loot.BLAST or pos.x > 960.0+Loot.BLAST: continue
		match String(obj.kind):
			Loot.CHEST:
				var assets: Array=CHESTS[obj.tier]
				sprite(v,assets[1] if obj.state=="open" else assets[0],pos,50.0,float(assets[2]))
			Loot.CRATE:
				sprite(v,WOOD if obj.state=="spent" else CRATE,pos,46.0,251.0)
			Loot.BARREL:
				var live:bool=obj.state=="live"
				var tint:=Color.WHITE
				if live:
					var t:=1.0-clampf(float(obj.fuse)/Loot.FUSE,0,1)
					var pulse:=sin(v.clock*lerpf(20,33,t))*.5+.5
					var center:=pos-Vector2(0,22.0)
					v.draw_arc(center,Loot.BLAST,0,TAU,32,Color(EMBER,.47+pulse*.37),2.1,true)
					v.draw_arc(center,Loot.BLAST-5,0,maxf(.02,TAU*t),32,Color("#ffd184"),2.8,true)
					tint=Color.WHITE.lerp(Color("#ff9666"),pulse*.6)
				sprite(v,STAVES if obj.state=="spent" else BARREL,pos,48.0,269.0,tint)

static func effect(v,fx:Dictionary,origin:Vector2) -> bool:
	match String(fx.kind):
		"loot_blast":
			var t:=1.0-clampf(float(fx.life)/.42,0,1)
			var width:=lerpf(30.0,Loot.BLAST*2.0,sqrt(t))
			var size:=BLAST.get_size()*(width/BLAST.get_width())
			v.draw_texture_rect(BLAST,Rect2(origin-size*.5,size),false,Color(1.0,1.0,1.0,pow(1.0-t,.7)))
			return true
		"loot_wood":
			var t:=1.0-clampf(float(fx.life)/.35,0,1)
			for k in range(5):
				var start:=origin+Vector2((k-2)*26*t,-sin(PI*t)*(14+3*k))
				v.draw_line(start,start+Vector2(4,4*sin(k+t*7)),Color(.81,.57,.35,1.0-t),2,true)
			return true
		"loot_gold":
			var t:=1.0-clampf(float(fx.life)/.76,0,1)
			var foot:=origin-Vector2(8,16*t)
			sprite(v,COINS,foot,19,182,Color(1.0,1.0,1.0,minf(float(fx.life)*4,1)))
	return false
