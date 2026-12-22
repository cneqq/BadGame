extends RefCounted
# Combat button art, not controls: the renderer deliberately never owns a hitbox.
# Approved forge and frost templates cover the same rectangles in every preset.
const FORGE=preload("res://assets/controls/forge.png")
const FROST=preload("res://assets/controls/frost.png")
const IDLE := 0
const PRESSED := 1
const COOLDOWN := 2
const SIZE := Vector2i(822,806)
const ROW_START := 2
const ROW_PITCH := 166
const FRAMES := {
	"move":Vector3i(2,164,144),
	"drop":Vector3i(170,136,144),
	"jump":Vector3i(310,162,138),
	"skill":Vector3i(476,156,138),
	"attack":Vector3i(636,184,162),
}

static func theme_for(hero: int) -> Texture2D:
	return FROST if hero==1 else FORGE

static func kind_for(action: String) -> String:
	match action:
		"left","right": return "move"
		"fury","mark": return "skill"
		_: return action

static func state_for(pressed: bool,cooldown: float) -> int:
	if cooldown>0.0: return COOLDOWN
	return PRESSED if pressed else IDLE

static func region(kind: String,state: int,preset: int) -> Rect2:
	var outlined := preset==2
	if kind=="skill" and state==COOLDOWN:
		return Rect2(162 if outlined else 2,666,156,138)
	var data: Vector3i=FRAMES.get(kind,FRAMES["move"])
	var row:=int(outlined)*2+int(state==PRESSED)
	return Rect2(data.x,ROW_START+row*ROW_PITCH,data.y,data.z)

static func tint(preset: int,state: int) -> Color:
	# "Лёгкие" reduce frame opacity, "Контрастные" are solid. "Контурные"
	# use their own baked outline and reduced fill without changing geometry.
	return Color(1.,1.,1.,.91 if state==PRESSED else .80) if preset==0 else Color.WHITE

static func lettering(hero: int) -> Color:
	return Color("#eff8ff") if hero==1 else Color("#fff1e3")
