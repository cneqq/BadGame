extends "res://game/crossing.gd"
## An optional upper route OVER the existing parkour basin. The base class
## still owns its unmodified floor, recovery ledges and eastern stairs.
const KEY_ACTION := "short_bridge_key"
const OPEN_ACTION := "short_bridge_open"
const KEY_ART := preload("res://game/night_key_ink.gd")
const RoutePropArt := preload("res://game/route_prop_art.gd")
const DECK_ART := preload("res://assets/scaffold_deck.svg")
const DEPLOY_SECONDS := 0.60
const LEVEL := 66.0
const WIDTH := 256.0
var carrying_key := false
var lowering := -1.0

func landing() -> Vector2:
	# Western edge of the original middle chest platform.
	return Vector2(origin_x+337.0,FLOOR-LEVEL)

func deck() -> Rect2:
	return Rect2(landing()-Vector2(WIDTH,0),Vector2(WIDTH,15))

func approach() -> Rect2:
	return Rect2(deck().position-Vector2(88.0,0),Vector2(88,15))

func key_foot() -> Vector2:
	# Within the first one-way escape step. Can be picked up and left
	# using walking and jumping even on Hard and without a single item.
	return Vector2(left+39.0,FLOOR+48.0)

func lock_foot() -> Vector2:
	return deck().position-Vector2(28,0)

func solid_deck() -> bool:
	return lowering>=DEPLOY_SECONDS

func _near(r,foot:Vector2) -> bool:
	return r.state=="combat" and r.grounded and not r.climbing and not r.night_controls_locked() and absf(r.p.x-foot.x)<41.0 and absf(r.p.y-foot.y)<5.0

func action(r) -> String:
	if lowering>=0.0: return ""
	if not carrying_key and _near(r,key_foot()): return KEY_ACTION
	if carrying_key and _near(r,lock_foot()): return OPEN_ACTION
	return ""

func needs_key(r) -> bool:
	return lowering<0.0 and not carrying_key and _near(r,lock_foot())

func use(r) -> bool:
	match action(r):
		KEY_ACTION: carrying_key=true
		OPEN_ACTION:
			carrying_key=false
			lowering=0.0
		_: return false
	r.audio_cue.emit("tap")
	return true

func advance_deck(dt:float) -> bool:
	if lowering<0 or solid_deck(): return false
	lowering=minf(lowering+dt,DEPLOY_SECONDS)
	return solid_deck()

func paint(c,cam:float,ink) -> void:
	super.paint(c,cam,ink)
	var start:=deck().position-Vector2(cam,0)
	if start.x>1500 or start.x+WIDTH < -510: return
	# The launch platform is already drawn by the normal scaffold renderer.
	# Show its footing on the bank, rather than a floating start platform.
	for offset:float in [-76.0,-11.0]:
		var post:=start+Vector2(offset,8.0)
		c.draw_line(post,Vector2(post.x,FLOOR+1.0),Color("#493831"),6,true)
	var lock:=lock_foot()-Vector2(cam,0)
	if lowering<0:
		KEY_ART._padlock(c,lock-Vector2(0,12))
		if not carrying_key:
			KEY_ART.icon(c,key_foot()-Vector2(cam,0),24)
	# Retractable deck is inaccessible during its short extension. Once it
	# latches, one rect is shared by hero, AI and projectile geometry.
	if lowering<0: return
	var length:=WIDTH*smoothstep(0.0,DEPLOY_SECONDS,lowering)
	if RoutePropArt.deck(c,start,WIDTH,length): return
	var part:=WIDTH/4.0
	var art_size:=DECK_ART.get_size()
	for seg in 4:
		var w:=clampf(length-seg*part,0,part)
		if w<=0: break
		c.draw_texture_rect_region(DECK_ART,Rect2(start+Vector2(seg*part,0),Vector2(w,15)),Rect2(Vector2.ZERO,Vector2(art_size.x*w/part,art_size.y)))
