extends RefCounted
## Chain-hung boards are registered to real tops. The sagging cable is
## scenery (thin/broken silhouette unlike a thick, horizontal walking lip).
const ADIT := preload("res://assets/regions/cave/background/mine.png")
const FALLS := preload("res://assets/regions/ice/background/frozen_falls.png")

static func backdrop(c,f:Dictionary,ice:bool,cam:float,bounds:Rect2)->void:
	if f.is_empty(): return
	var l:float=f.left-cam
	var w:float=f.right-f.left
	if l+w+12<bounds.position.x or l-12>bounds.end.x: return
	var art:=FALLS if ice else ADIT
	var image_width:=w+24.0
	var h:=image_width*art.get_height()/art.get_width()
	# Seat the dark rear wall below the sampled floor. It has no collision.
	var y:float=f.reward_foot.y+8.0-h
	c.draw_texture_rect(art,Rect2(l-12.0,y,image_width,h),false,
		Color(.49,.65,.76,.66) if ice else Color(.60,.57,.53,.74))

static func mine(c,f:Dictionary,cam:float,bounds:Rect2,ink)->void:
	if f.is_empty(): return
	var l:float=f.left-cam
	var r:float=f.right-cam
	if r+10<bounds.position.x or l-10>bounds.end.x: return
	var floor_y:float=f.decks[0].position.y+10
	var cable:=PackedVector2Array()
	for i in range(17):
		var t:=i/16.0
		cable.append(Vector2(lerpf(l,r,t),floor_y-110.0+25.0*4*t*(1-t)))
	for x:float in [l,r]:
		c.draw_line(Vector2(x,floor_y),Vector2(x,floor_y-113),Color("#352a2a"),6,true)
		c.draw_line(Vector2(x-1,floor_y),Vector2(x-1,floor_y-113),Color("#987454"),2,true)
	c.draw_polyline(cable,Color("#373238"),4,true)
	c.draw_polyline(cable,Color("#b29c83"),1.4,true)
	for deck:Rect2 in f.decks:
		var t:float=(deck.get_center().x-f.left)/(f.right-f.left)
		ink.surface(c,{"deck":deck,"mount":Vector2(deck.get_center().x,floor_y-110.0+25.0*4*t*(1-t))},cam,bounds)
