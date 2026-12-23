extends SceneTree

const Model = preload("res://game/run_model.gd")
const STEP := 1.0/60.0
const SAMPLES := 20
var failures: Array[String] = []
var climbs := 0

func _initialize() -> void:
	var model = Model.new()
	for hero in [0,1,2]:
		for seed_value in range(SAMPLES):
			model.start(hero, seed_value)
			for stage in range(Model.World.NAMES.size()):
				model.stage = stage
				model.enter_stage()
				# Use production movement only. Isolate geometry: no combat, teleport,
				# gear, buffs or phase-through to get from the entry to the exit.
				if not cross(model,model.gate_x(),1):
					failures.append("east, hero %s seed %s stage %s at %s" % [hero,seed_value,stage,model.p])
				if not cross(model,130,-1):
					failures.append("west, hero %s seed %s stage %s at %s" % [hero,seed_value,stage,model.p])
				# Independently exercise every reachable ladder at both endpoints.
				# Starting from its foot here isolates ladder physics from combat.
				for rung in model.ladders():
					model.p = Vector2(rung.get_center().x,rung.end.y)
					model.v = Vector2.ZERO
					model.grounded = true
					model.climbing = false
					for _i in range(80):
						model.move(STEP,0,-1)
						if absf(model.p.y-rung.position.y)<0.02: break
					model.move(STEP,0,0)
					if absf(model.p.y-rung.position.y)>0.02 or not model.grounded:
						failures.append("ascend seed %s: %s" % [seed_value,rung])
					for _i in range(80):
						model.move(STEP,0,1)
						if absf(model.p.y-rung.end.y)<0.02: break
					model.move(STEP,0,0)
					if absf(model.p.y-rung.end.y)>0.02 or not model.grounded:
						failures.append("descend seed %s: %s" % [seed_value,rung])
					climbs += 2
	if not failures.is_empty():
		for issue in failures.slice(0,10): push_error(issue)
		quit(1)
		return
	print("Actual model movement at 60 ticks/s: 3 heroes × %s seeds × %s locations × 2 directions, %s ladder ascents/descents. No combat or device rendering simulated." % [SAMPLES,Model.World.NAMES.size(),climbs])
	quit(0)

func cross(model, target: float, direction: int) -> bool:
	for _i in range(2200):
		if (model.p.x-target)*direction >= -3: return true
		if model.world_action()=="bridge": model.interact_world()
		var prev_x: float = model.p.x
		model.move(STEP,direction,0)
		# Include the hidden ice trigger but not AI or ambient cave damage in
		# this geometry-only sweep; the real UI scenario covers those ticks.
		if model.stage==2: model.world.crossing(2).step(model,STEP)
		if model.grounded and absf(model.p.x-prev_x)<.02:
			model.jump()
	return false
