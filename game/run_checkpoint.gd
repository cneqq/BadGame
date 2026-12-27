extends RefCounted
## Only stable boundaries are persisted. Rooms and enemies are regenerated from
## the seed. A saved portal resumes before the draft, never inside combat.
const Run = preload("res://game/run_model.gd")
const VERSION := 1
const MAX_BYTES := 512 * 1024
const FIELDS := [
	"stage", "level", "xp", "hp", "mana", "elapsed", "run_kills", "low_hp",
	"mine_boss_defeated", "boss_defeated", "next_jump", "hit_cd", "immunity",
	"attack_anim", "slow", "fury", "mana_flash", "haste_left", "haste_scale",
	"guard_left", "guard_scale"
]
var path := "user://run.checkpoint"

func save(r: Run) -> bool:
	if not r.next_shop or (r.state != "combat" and not r.has_passive_draft()): return false
	# A swamp save is made on arrival, not after a fight or during the sink.
	if r.swamp and r.swamp.age>0.00001: return false
	var data := {
		"ghost_campaign":5,
		"swamp":r.swamp!=null,"growth":r.butcher_growth,"hook_bonus":r.hook_bonus,"dive_ready":r.dive_ready,
		"cursed":r.cursed, "blessing":r.blessing,
		"version":VERSION, "hero":r.hero, "difficulty":r.difficulty,
		"seed":r.world.run_seed, "rng":r.rng.state, "portal":r.has_passive_draft(),
		"shop":r.shop.snapshot(), "passives":r.passives._owned,
		"tool":r.tools.held, "tool_ready":r.tools.ready_at,
		"swings":r.passives._landed_swings, "dash":r.gear_dash._ready_at,
		"cooldowns":r.cooldowns, "frames":r.ghost_trace._frames,
		"map":r.ghost_trace._map
	}
	if r.hero==Run.STATS.HUMAN:
		data.human=[r.human.altered,r.human._transformed_before,r.human._mana,r.human.switch_left,r.human._last_creep]
		data.human_skill_order=2
	for key in FIELDS: data[key] = r.get(key)
	return _write(data)

# Commit only the unique choice, keeping all other progress at stage entry.
func remember_tool(r: Run) -> bool:
	var data := read()
	if data.is_empty() or data.seed!=r.world.run_seed or data.stage!=r.stage or data.portal: return false
	if data.get("tool","")!="" or r.tools.held not in Run.FieldTools.IDS: return false
	data.tool = r.tools.held
	return _write(data)

func _write(data: Dictionary) -> bool:
	var bytes := var_to_bytes(data)
	bytes.append_array(Run.GhostTrace._sha(bytes))
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	var written := file.store_buffer(bytes)
	file.flush()
	var ok := written and file.get_error()==OK
	file.close()
	if not ok or read_file(path+".tmp").is_empty(): return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,path+".prev")!=OK: return false
	if DirAccess.rename_absolute(path+".tmp",path)!=OK: return false
	if FileAccess.file_exists(path+".prev"): DirAccess.remove_absolute(path+".prev")
	return true

func clear() -> void:
	for suffix in ["",".prev",".tmp"]:
		if FileAccess.file_exists(path+suffix) and DirAccess.remove_absolute(path+suffix)!=OK:
			push_warning("Не удалось удалить сохранение забега")

func read_file(filename: String) -> Dictionary:
	if not FileAccess.file_exists(filename): return {}
	var file := FileAccess.open(filename,FileAccess.READ)
	if not file or file.get_length()<=32 or file.get_length()>MAX_BYTES: return {}
	var bytes := file.get_buffer(file.get_length()-32)
	if Run.GhostTrace._sha(bytes)!=file.get_buffer(32): return {}
	var data = bytes_to_var(bytes)
	if not data is Dictionary or data.get("version")!=VERSION: return {}
	if not data.has_all(FIELDS) or not data.has_all(["hero","difficulty","seed","rng","portal",
			"shop","passives","swings","dash","cooldowns","frames","map"]): return {}
	if data.hero not in range(Run.STATS.HEROES.size()) or data.difficulty not in range(Run.Challenge.NAMES.size()): return {}
	if data.stage not in range(Run.World.NAMES.size()) or (data.portal and data.stage+1>=Run.World.NAMES.size()): return {}
	if data.get("swamp",false) is not bool or (data.get("swamp",false) and (data.stage!=3 or data.portal)): return {}
	if data.get("ghost_campaign",0) not in [0,5]: return {}
	if data.level<1 or data.level>Run.XP_STEP.size()+1 or data.hp<=0 or data.seed<0: return {}
	if data.passives.size()!=data.stage or data.cooldowns.size()!=2: return {}
	if data.frames.size()%Run.GhostTrace.FRAME!=0: return {}
	return data

func read() -> Dictionary:
	var data := read_file(path)
	return read_file(path+".prev") if data.is_empty() else data

func restore(data: Dictionary, show_ghost: bool) -> Run:
	if data.is_empty(): return null
	var r := Run.new(true)
	r.difficulty = data.difficulty
	r.ghost_enabled = show_ghost
	r.prepare_run(data.hero,data.seed)
	var campaign:=int(data.get("ghost_campaign",0))
	var signature:=Run.GhostTrace._legacy_layout_signature(r.world) if campaign==0 else r.ghost_trace._map
	if signature!=data.map or not r.shop.restore(data.shop): return null
	if data.get("cursed",false) is not bool or data.get("blessing","") not in ["","armor","speed"]: return null
	if r.hero==2:
		r.butcher_growth=data.get("growth",0)
		r.hook_bonus=data.get("hook_bonus",false)
	r.dive_ready=data.get("dive_ready",0.0)
	r.cursed=data.get("cursed",false)
	r.blessing=data.get("blessing","")
	if r.hero==Run.STATS.HUMAN:
		var form:Array=data.get("human",[])
		if form.size()!=5 or (form[4]!="" and form[4] not in r.human.SUMMON_ARCHETYPES): return null
		r.human.altered=form[0]
		r.human._transformed_before=form[1]
		r.human.configure_mana_cap(r.stats().mana+r.shop.bonus("max_mana"),false)
		r.human._mana=clampf(form[2],0,r.human.mana_capacity())
		r.human.switch_left=clampf(form[3],0,20)
		r.human._last_creep=form[4]
	r.refresh_equipped_caps()
	if data.hp>r.max_hp or data.mana>r.max_mana: return null
	for key in FIELDS: r.set(key,data[key])
	for i in r.stage:
		if not r.passives.choose(i+1,data.passives[i]): return null
	r.passives._landed_swings = data.swings
	r.cooldowns.assign(data.cooldowns)
	# 0.4.20 Human saves placed the 20s form switch in the first slot.
	# Maintain the remaining cooldowns, but map old slots to the corrected
	# controls exactly once. Other heroes keep their original ordering.
	if r.hero==Run.STATS.HUMAN and data.get("human_skill_order",1)==1:
		r.cooldowns=[r.cooldowns[1],r.cooldowns[0]]
	r.skill_ranks.fill(mini(r.level,Run.MAX_SKILL_RANK))
	r.gear_dash._ready_at = data.dash
	var tool: String = data.get("tool","")
	if tool!="" and tool not in Run.FieldTools.IDS: return null
	r.tools.held = tool
	r.tools.ready_at = data.get("tool_ready",0.0)
	r.rng.state = data.rng
	# Legacy records mix maps/chapters. Restore compatible gameplay without
	# promoting their partial ghost to the new campaign. New valid prefixes
	# may continue from the same clock, including from the swamp entry.
	var in_swamp:bool=data.get("swamp",false)
	var logical_stage:int=Run.GhostTrace.FINAL_STAGE if in_swamp else r.stage
	var recording:bool=campaign==5 and Run.GhostTrace._valid_prefix(data.frames,roundi(r.elapsed*1000),logical_stage,r.hero)
	if recording: recording=Run.GhostTrace._within_world(data.frames,r.world)
	r.ghost_trace._frames = data.frames if recording else PackedByteArray()
	r.ghost_trace._recording = recording
	if data.portal:
		r.ghost_trace._stage = r.stage
		r.pending_stage = r.stage+1
	else:
		r.ghost_trace._stage = r.stage-1
		if in_swamp:
			# Restore the underlying Night model without writing another
			# Night frame. Seat the existing logical-stage-four entrance.
			r.ghost_trace._recording=false
		r.enter_stage()
		if in_swamp:
			if r.stage!=3: return null
			r.final_boss_defeated=true
			r.swamp=Run.Chapter.new()
			r.swamp.enter(r)
			r.hp=data.hp
			r.rng.state=data.rng
			r.ghost_trace._stage=logical_stage-1
			r.ghost_trace._recording=recording
			r.ghost_trace.enter(r)
	return r
