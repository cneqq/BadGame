extends RefCounted
## Drawing coordinates only: never feed these values to collisions, projectiles
## or combat. The picker/portraits intentionally keep their own scale.
const SCALE := 0.94

static func height(base:float)->float:
	return base*SCALE

static func socket(feet:Vector2,physical:Vector2,extra:Vector2=Vector2.ONE)->Vector2:
	return feet+(physical-feet)*SCALE*extra

# Correct a departing/returning hook right at the hand; ease the difference out
# in the first few pixels so most of its flight is the exact simulated path.
static func free_tip(physical_hand:Vector2,ink_hand:Vector2,tip:Vector2)->Vector2:
	return tip+(ink_hand-physical_hand)*(1.0-smoothstep(0.0,28.0,tip.distance_to(physical_hand)))
