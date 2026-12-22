extends Node2D
## Run this scene with F6. Each cell has an independent replay timer.
const NAMES := ["chest","rare","epic","crate","barrel","lever","gate","altar","hatch","lift","winch","ice","rocks","icicles","dash","hit","purchase","upgrade","branch","reward"]
const LABELS := ["Сундук","Редкий","Эпический","Ящик","Бочка","Рычаг","Решётка","Алтарь","Люк","Подъёмник","Лебёдка","Лёд","Обвал","Сосульки","Рывок","Удар","Покупка","Улучшение","Ветка","Золото"]
var motion=preload("res://game/expansion_motion.gd").new()
var ages:=PackedFloat32Array()
var time:=0.0

func _ready() -> void:
	ages.resize(NAMES.size())
	ages.fill(-.55)

func _process(dt:float) -> void:
	time+=dt
	for i in NAMES.size():
		ages[i]+=dt
		if ages[i]>1.9: ages[i]=-.55
	queue_redraw()

func _input(e:InputEvent) -> void:
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
		var local:Vector2=get_canvas_transform().affine_inverse()*e.position
		if Rect2(0,0,960,540).has_point(local):
			ages[floori(local.y/135)*5+floori(local.x/192)]=0

func _draw() -> void:
	draw_rect(Rect2(0,0,960,540),Color("#101925"))
	for i in NAMES.size():
		var p:=Vector2(i%5*192+96,floori(i/5.0)*135+102)
		draw_rect(Rect2(p-Vector2(94,100),Vector2(188,131)),Color("#1c2a3c"))
		draw_line(p-Vector2(70,0),p+Vector2(70,0),Color("#47556a"))
		draw_set_transform(p,0,Vector2(.75,.75))
		if NAMES[i]=="reward": motion.reward(self,Vector2.ZERO,ages[i])
		else: motion.play(self,NAMES[i],Vector2.ZERO,ages[i])
		draw_set_transform(Vector2.ZERO)
		draw_string(ThemeDB.fallback_font,p+Vector2(-90,21),LABELS[i],HORIZONTAL_ALIGNMENT_CENTER,180,15,Color("#f4ddba"))
