extends Node2D
# In expanded mode the game still plays on its unchanged 960x540 stage.
# Paint only the surplus behind the screen transition, covering out-of-view
# draw calls that used to be clipped by the native letterbox.
const BOARD := Vector2(960,540)
var area := Rect2(Vector2.ZERO,BOARD)
var palette := [Color("#122034"),Color("#0d1724")]
var last_stage:=-1
var was_running:=false
var result_shade := 0.0

func set_area(rect: Rect2) -> void:
	area=rect
	queue_redraw()

func appearance(stage: int,game_running: bool) -> void:
	if stage==last_stage and game_running==was_running: return
	last_stage=stage
	was_running=game_running
	var pair := [Color("#122034"),Color("#0d1724")]
	if game_running:
		match stage:
			0: pair=[Color("#324853"),Color("#3b3038")]
			1: pair=[Color("#202d3f"),Color("#24313e")]
			2: pair=[Color("#233848"),Color("#293d4d")]
			3: pair=[Color("#171c34"),Color("#24343c")]
	if pair==palette: return
	palette=pair
	queue_redraw()

func _draw() -> void:
	# List disjoint surplus regions. The combat world canvas remains exactly
	# as before; neither HUD elements nor margins are scaled independently.
	if area.position.y<0.0:
		paint(Rect2(area.position,Vector2(area.size.x,-area.position.y)))
	if area.end.y>BOARD.y:
		paint(Rect2(Vector2(area.position.x,BOARD.y),Vector2(area.size.x,area.end.y-BOARD.y)))
	if area.position.x<0.0:
		paint(Rect2(Vector2(area.position.x,0),Vector2(-area.position.x,BOARD.y)))
	if area.end.x>BOARD.x:
		paint(Rect2(Vector2(BOARD.x,0),Vector2(area.end.x-BOARD.x,BOARD.y)))

func shade(amount: float) -> void:
	if is_equal_approx(result_shade,amount): return
	result_shade=amount
	queue_redraw()

func paint(r: Rect2) -> void:
	var c0: Color=palette[0].lerp(palette[1],clampf(r.position.y/BOARD.y,0.,1.))
	var c1: Color=palette[0].lerp(palette[1],clampf(r.end.y/BOARD.y,0.,1.))
	draw_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([c0,c0,c1,c1]))
	if result_shade>0.0: draw_rect(r,Color(Color("#0c141b"),result_shade))
