extends "res://game/crossing.gd"
## Short lockable crossing. The top has exactly two banks until the bridge
## extends; the basin is a recovery lane leading BACK to the approach.
const KEY_ACTION := "short_bridge_key"
const OPEN_ACTION := "short_bridge_open"
const KEY_ART := preload("res://game/night_key_ink.gd")
const RoutePropArt := preload("res://game/route_prop_art.gd")
const DECK_ART := preload("res://assets/scaffold_deck.svg")
const DEPLOY_SECONDS := 0.60
const WIDTH := 248.0
const BANK_OFFSET := 202.0
const INTERACT_REACH := 41.0
const INTERACT_LEVEL := 5.0
var _key_site := Vector2.ZERO
var key_room_id := ""
var key_room_origin := -1.0
var carrying_key := false
var lowering := -1.0

func configure(index:int,origin:float,near_hinge:bool=false)->void:
	super.configure(index,origin,near_hinge)
	left=origin+BANK_OFFSET
	_key_site=Vector2(left-126.0,FLOOR)
	key_room_id=""
	key_room_origin=-1.0
	carrying_key=false
	lowering=-1.0

func span()->float: return WIDTH

func terrain_cuts()->Array[float]:
	return [left,left+WIDTH]

func height(x:float)->float:
	return FLOOR+DEPTH if inside(x) else FLOOR

func landing() -> Vector2:
	return Vector2(left+WIDTH,FLOOR)

func deck() -> Rect2:
	return Rect2(left,FLOOR,WIDTH,15.0)

func approach() -> Rect2:
	# The walkable launch bank is now ordinary flat terrain, not a floating
	# one-way scaffold that can catch the player and shorten the real gap.
	return Rect2(left-170.0,FLOOR,170.0,15.0)

func reward_foot()->Vector2:
	return landing()+Vector2(70.0,0.0)

func escape_steps()->Array[Rect2]:
	# Narrow emergency ledges seated into the WESTERN wall only. A fallen
	# hero may jump back without dash/gear, even with Hard jump cooldown.
	return [Rect2(left,FLOOR+48.0,38.0,18.0),Rect2(left,FLOOR+96.0,52.0,18.0)]

func constrain(r,old:float)->void:
	# Both walls share the ground's actual rim. Do not let the generic
	# terrain snap pull feet through the east wall from the bottom. Near the
	# rim, release contact so a correctly timed aerial crossing stays valid.
	if not inside(old) or r.p.y<=FLOOR+.05: return
	var inset:float=r.PLAYER_HALF*clampf((r.p.y-FLOOR)/18.0,.03,1.0)
	var bound_left:=left+inset
	var bound_right:=left+WIDTH-inset
	if r.p.x<bound_left:
		r.p.x=bound_left
		r.v.x=maxf(0.0,r.v.x)
	if r.p.x>bound_right:
		r.p.x=bound_right
		r.v.x=minf(0.0,r.v.x)

# Reject projectiles crossing either subsurface wall or the actual bottom.
# The shared combat solids handle recovery ledges/the deployed deck itself.
func limit(a:Vector2,b:Vector2)->float:
	if maxf(a.y,b.y)<=FLOOR or maxf(a.x,b.x)<left or minf(a.x,b.x)>left+WIDTH: return 1.0
	var near:=1.0
	if absf(b.x-a.x)>.001:
		for edge:float in [left,left+WIDTH]:
			var u:float=(edge-a.x)/(b.x-a.x)
			if u>0 and u<near and lerpf(a.y,b.y,u)>FLOOR+.05: near=u
	if b.y>a.y:
		var u:float=(FLOOR+DEPTH-a.y)/(b.y-a.y)
		if u>=0 and u<near and inside(lerpf(a.x,b.x,u)): near=u
	return near

func set_key_site(foot:Vector2,room_id:String,origin:float)->void:
	_key_site=foot
	key_room_id=room_id
	key_room_origin=origin

func key_foot() -> Vector2:
	return _key_site

func lock_foot() -> Vector2:
	return Vector2(left-32.0,FLOOR)

func solid_deck() -> bool:
	return lowering>=DEPLOY_SECONDS

func _near(r,foot:Vector2) -> bool:
	return r.state=="combat" and r.grounded and not r.climbing and not r.night_controls_locked() and absf(r.p.x-foot.x)<INTERACT_REACH and absf(r.p.y-foot.y)<INTERACT_LEVEL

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
	# Key culling is independent from the bridge; the player sees its
	# collectible BEFORE the gap has entered the camera.
	if lowering<0 and not carrying_key:
		var key:=key_foot()-Vector2(cam,0)
		var view:Rect2=c.gutter.area
		if key.x>=view.position.x-32 and key.x<=view.end.x+32:
			c.draw_circle(key-Vector2(0,14),18,Color(Color("#f4d293"),.19),true,-1,true)
			KEY_ART.icon(c,key,24)
	var start:=deck().position-Vector2(cam,0)
	if start.x>1500 or start.x+WIDTH < -510: return
	# Show a rooted latch housing on each bank. The retracted span remains
	# visibly empty in between; nothing resembles an invisible foothold.
	for edge:Vector2 in [start,start+Vector2(WIDTH,0)]:
		var side:=1.0 if edge.x>start.x else -1.0
		var footing:=edge+Vector2(side*6.0,0.0)
		var pin:=footing-Vector2(0,20.0)
		c.draw_line(footing,pin,Color("#372c2d"),10,true)
		c.draw_line(footing-Vector2(2,0),pin-Vector2(2,0),Color("#a27a48"),2,true)
		c.draw_circle(pin,5.0,Color("#554751"),true,-1,true)
		c.draw_circle(pin,2.0,Color("#e4c185"))
	var lock:=lock_foot()-Vector2(cam,0)
	if lowering<0:
		# Attach the lock icon to a small planted sign, and visibly distinguish
		# the key in an earlier structure from the chest on the far bank.
		c.draw_line(lock,lock-Vector2(0,25),Color("#7b6244"),4,true)
		KEY_ART._padlock(c,lock-Vector2(0,26))
		if not carrying_key:
			# A small painted arrow sends the player back into the previous
			# structures without adding to the HUD during ordinary movement.
			var tip:=lock-Vector2(13,8)
			c.draw_line(tip,tip+Vector2(12,0),Color("#edcc93"),2,true)
			c.draw_polyline(PackedVector2Array([tip+Vector2(5,-4),tip,tip+Vector2(5,4)]),Color("#edcc93"),2,true)
		else:
			var tag:=lock-Vector2(0,26)
			c.draw_circle(tag,11.0,Color(Color("#c2e6a1"),.32),true,-1,true)
			c.draw_circle(tag,10.5,Color("#bde19d"),false,1.5,true)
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
