extends RefCounted
# Original-sized painted flat artwork is kept at aspect 1859:846.
# Position and effect id of each cropped sprite in the 1536 by 699 plate.
const SIZE := Vector2i(1536,699)
const LAYERS := [
	["heat",Vector2i(0,77),2],
	["hunter",Vector2i(81,185),0],
	["archer",Vector2i(1041,171),1],
	["flame",Vector2i(0,125),3],
]
