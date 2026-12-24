extends RefCounted
## Three non-overlapping cuts from the approved drawing. Fixed block seats
## into the OLD scaffold underside, hanging chains join it to the real deck.
const PATH := "res://assets/expansion/mine/swinging_platform.png"
const MOUNT := Rect2(111,27,125,69)
const LINK := Rect2(116,102,18,18)
const DECK := Rect2(88,177,172,56)
const LIP := 181.0
var art:Texture2D

func _chain(c:CanvasItem,start:Vector2,finish:Vector2)->void:
	var v:=finish-start
	var total:=v.length()
	if total<=.01: return
	var dir:=v/total
	var side:=Vector2(-dir.y,dir.x)*2.1
	var uv:=art.get_size()
	var offset:=0.0
	while offset<total-.01:
		var step:=minf(6,total-offset)
		var a:=start+dir*offset
		var b:=a+dir*step
		var origin:=LINK.position/uv
		var u:=Vector2(LINK.size.x,0)/uv
		var h:=Vector2(0,LINK.size.y*step/6.0)/uv
		c.draw_polygon(PackedVector2Array([a-side,a+side,b+side,b-side]),PackedColorArray([Color.WHITE]),
			PackedVector2Array([origin,origin+u,origin+u+h,origin+h]),art)
		offset+=step

func surface(c:CanvasItem,state:Dictionary,cam:float,bounds:Rect2)->void:
	if state.is_empty(): return
	var deck:Rect2=state.deck
	deck.position.x-=cam
	if deck.position.x>bounds.end.x+65 or deck.end.x<bounds.position.x-65: return
	if art==null: art=load(PATH) as Texture2D
	if art==null: return
	var mount:Vector2=state.mount-Vector2(cam,0)
	var scale:=deck.size.x/DECK.size.x
	# Centre of the pair of pulleys is fixed; the horizontal foot-contact
	# edge and painted board move together while both chain lengths agree.
	var mount_scale:=.36
	var mount_rect:=Rect2(mount-Vector2(MOUNT.size.x*mount_scale*.5,2.0),MOUNT.size*mount_scale)
	for side:float in [-1,1]:
		var start:=mount+Vector2(side*16.5,20.0)
		var stop:=Vector2(deck.get_center().x+side*16.5,deck.position.y+2.0)
		_chain(c,start,stop)
	c.draw_texture_rect_region(art,mount_rect,MOUNT)
	var pos:=deck.position-Vector2(0,(LIP-DECK.position.y)*scale)
	c.draw_texture_rect_region(art,Rect2(pos,DECK.size*scale),DECK)
