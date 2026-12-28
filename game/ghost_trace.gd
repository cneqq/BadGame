extends RefCounted
## Local visual-only best-run trace. No inputs, game state, player data, or
## serialized objects. The clock comes from Run.elapsed, not a wall clock.
const Stats := preload("res://game/stats.gd")
const MAGIC := 0x42474854
const FORMAT := 2
# Bump this if movement or the map's compatibility contract changes.
const MAP_REVISION := 3
const LEGACY_MAP_REVISION := 2
const DIRECTORY := "user://speedrun_ghosts_campaign5"
const FINAL_STAGE := 4
const INTERVAL := 1.0/15.0
const MAX_SECONDS := 1800.0
const MAX_FRAMES := 29000
const HEADER := 60
const FRAME := 12
const DIGEST := 32
const MAX_BYTES := HEADER+MAX_FRAMES*FRAME+DIGEST
const POSES := ["idle","run","air","climb","attack","skill"]
const FLAG_FACE := 8
const FLAG_BREAK := 16
const FLAG_ALTERED := 32
const POS_SCALE := 8.0

var directory := DIRECTORY
var _cache: Dictionary = {}
var _cache_dir := ""
var _playback: Dictionary = {}
var _mode := -1
var _hero := -1
var _seed := -1
var _map := PackedByteArray()
var _frames := PackedByteArray()
var _recording := false
var _stage := -1
var _last_tick := Vector2.ZERO
var _last_time := -1.0
var _next_sample := 0.0
var _last_flags := 0

static func _sha(bytes:PackedByteArray)->PackedByteArray:
	var sha:=HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(bytes)
	return sha.finish()

static func _legacy_layout_signature(world)->PackedByteArray:
	# The generated geometry/encounters, including optional routes, is part
	# of the contract. Calculate once, before a run may mutate any room.
	var layout:Array=["badgame-map-v3",LEGACY_MAP_REVISION,world.run_seed]
	for i:int in range(4):
		var path=world.crossing(i)
		var gap=world.short_gap(i)
		var starter_floor:=PackedFloat32Array()
		for x:int in range(0,2001,4): starter_floor.append(world.starter_height(i,x))
		var gap_data:Array=[]
		if gap:
			gap_data=[gap.left,gap.span(),gap.depth(),gap.key_foot(),gap.lock_foot()]
		layout.append([world.width(i),world.gate_x(i),world.cabin(i),
			[path.left,path.span(),path.depth(),path.hinge_near,path.mine_floor],gap_data,starter_floor,
			world.rolling(i).sections,world.rocks(i),world.scaffolds(i),world.ladders(i),
			world.chunks(i),world.enemies(i),world.loot_props(i),
			world.fork_layout(i),world.swing_layout(i),world.crumble_layout(i),
			world.ice_slide_layout(i),world.ice_bridge_layout(i),world.secret_room_layout(i),
			world.timed_room_layout(i),world.bridge_flag_override() if i==0 else null])
	return _sha(var_to_bytes(layout))

static func _chapter():
	return load("res://game/swamp/chapter.gd")

static func _layout_signature(world)->PackedByteArray:
	return _sha(var_to_bytes(["badgame-campaign5",MAP_REVISION,
		_legacy_layout_signature(world),_chapter().geometry(world.run_seed)]))

static func stage_of(r)->int:
	return FINAL_STAGE if r.swamp != null else r.stage

static func completed(r)->bool:
	return (r.state=="won" and stage_of(r)==FINAL_STAGE and r.swamp.done and r.hp>0.0
		and r.mine_boss_defeated and r.boss_defeated and r.final_boss_defeated)

static func _slot(hero:int,mode:int)->String:
	return "%d-%d"%[hero,mode]

static func _allowed_slot(hero:int,mode:int)->bool:
	return hero>=0 and hero<Stats.HEROES.size() and mode>=0 and mode<3

func _path(hero:int,mode:int)->String:
	return directory.path_join(_slot(hero,mode)+".bgtrace")

func _sync_directory()->void:
	if _cache_dir!=directory:
		_cache.clear()
		_cache_dir=directory

func _stored(hero:int,mode:int)->Dictionary:
	_sync_directory()
	if not _allowed_slot(hero,mode): return {}
	var key:=_slot(hero,mode)
	if not _cache.has(key):
		var entry:=_read(_path(hero,mode),hero,mode)
		# Never advertise a stale record or use its time as the new threshold,
		# even before a run has chosen a seed. Keep its file until a valid win.
		if not entry.is_empty():
			var world=load("res://game/world.gd").new()
			world.generate(entry.seed)
			if entry.map!=_layout_signature(world) or not _within_world(entry.frames,world):
				entry={}
		_cache[key]=entry
	return _cache[key]

func best(hero:int,mode:int)->Dictionary:
	var entry:=_stored(hero,mode)
	if entry.is_empty(): return {}
	return {"seed":entry.seed,"time":float(entry.duration)/1000.0}

func reset_run()->void:
	_recording=false
	_playback={}
	_stage=-1
	_frames=PackedByteArray()
	_map=PackedByteArray()
	_last_time=-1.0
	_next_sample=0.0

## Returns false only if a matching-seed trace proved incompatible with the
## newly generated map, so automatic seed selection can revert to a fresh run.
func begin_run(r,show:bool)->bool:
	reset_run()
	_hero=r.hero
	_mode=r.difficulty
	_seed=r.world.run_seed
	if not _allowed_slot(_hero,_mode) or _seed<0: return true
	_map=_layout_signature(r.world)
	var old:=_stored(_hero,_mode)
	var compatible:=true
	if not old.is_empty() and old.seed==_seed:
		compatible=old.map==_map and _within_world(old.frames,r.world)
		if not compatible:
			# Keep the old file untouched until a new full victory can replace
			# it. Don't advertise incompatible metadata in this process.
			_cache[_slot(_hero,_mode)]={}
		elif show: _playback=old
	_recording=true
	return compatible

func enter(r)->void:
	if not _recording: return
	if stage_of(r)!=_stage+1:
		_recording=false
		_frames=PackedByteArray()
		return
	_stage=stage_of(r)
	_append(r,true)
	_last_tick=r.p
	_last_time=r.elapsed
	_next_sample=r.elapsed+INTERVAL

func _pose(r)->int:
	if r.climbing: return 3
	if r.attack_anim>0.0 or r.archer_release>0.0 or not r.butcher.action.is_empty():
		return 4 if r.visual_attack_kind=="attack" or r.visual_attack_kind=="basic" else 5
	if not r.grounded: return 2
	if absf(r.v.x)>15.0: return 1
	return 0

func _flags(r)->int:
	return _pose(r) | (FLAG_FACE if r.face>=0 else 0) | (FLAG_ALTERED if r.hero==Stats.HUMAN and r.human.altered else 0)

func capture(r,force:=false)->void:
	if not _recording: return
	if r.hero!=_hero or r.difficulty!=_mode or stage_of(r)!=_stage or r.elapsed>MAX_SECONDS or not is_finite(r.elapsed) or r.elapsed+0.00001<_last_time or not r.p.is_finite():
		_recording=false
		_frames=PackedByteArray()
		return
	var dt:float=maxf(0.0,r.elapsed-_last_time)
	# Fall recalls explicitly break the segment. Other large one-tick
	# displacements also must not draw a streak through walls or scenery.
	var crossing=r.world.crossing(r.stage)
	var gap=r.world.short_gap(r.stage)
	var reset:bool=not r.swamp and (crossing.return_fx>.40 or (gap and gap.return_fx>.40)) and r.p.distance_to(_last_tick)>32.0
	var discontinuity:bool=reset or r.p.distance_to(_last_tick)>maxf(48.0,dt*1400.0+4.0)
	if discontinuity and not _frames.is_empty():
		# Seat the old side at the preceding physical tick before jumping.
		_write(_last_time,_last_tick,_stage,_last_flags,false)
	if discontinuity or force or r.elapsed+0.00001>=_next_sample:
		_append(r,discontinuity)
		_next_sample=r.elapsed+INTERVAL
	_last_tick=r.p
	_last_time=r.elapsed
	_last_flags=_flags(r)

func _append(r,cut:bool)->void:
	_last_flags=_flags(r)
	_write(r.elapsed,r.p,stage_of(r),_last_flags,cut)

func _write(time:float,pos:Vector2,stage:int,flags:int,cut:bool)->void:
	if not _recording: return
	var t:=roundi(time*1000.0)
	var offset:=_frames.size()
	if t<0 or t>roundi(MAX_SECONDS*1000) or not pos.is_finite() or pos.x<0.0 or pos.x>100000.0 or pos.y< -500.0 or pos.y>3000.0 or offset>=MAX_FRAMES*FRAME:
		_recording=false
		_frames=PackedByteArray()
		return
	if offset>=FRAME and _frames.decode_u32(offset-FRAME)==t:
		# A final/forced sample may coincide with the regular grid. Replace
		# that same stage's sample, keeping a pre-existing segment break.
		if _frames.decode_u8(offset-FRAME+10)==stage:
			offset-=FRAME
			cut=cut or (_frames.decode_u8(offset+11)&FLAG_BREAK)!=0
	if _frames.size()==offset:
		_frames.resize(offset+FRAME)
	_frames.encode_u32(offset,t)
	_frames.encode_s32(offset+4,roundi(pos.x*POS_SCALE))
	_frames.encode_s16(offset+8,roundi(pos.y*POS_SCALE))
	_frames.encode_u8(offset+10,stage)
	_frames.encode_u8(offset+11,flags | (FLAG_BREAK if cut else 0))

func finish(r)->void:
	# Detached starts, abandoned runs, losses and incomplete stages never
	# become records. The existing per-difficulty numeric stats are separate.
	if not _recording: return
	if _stage==FINAL_STAGE and completed(r):
		capture(r,true)
		var duration:=roundi(r.elapsed*1000.0)
		var old:=_stored(_hero,_mode)
		if _recording and duration>0 and (old.is_empty() or duration<int(old.duration)):
			var entry:={"seed":_seed,"duration":duration,"map":_map,"frames":_frames}
			if _valid_frames(_frames,duration,_hero) and _save(_hero,_mode,entry):
				_cache[_slot(_hero,_mode)]=entry
	_recording=false
	_frames=PackedByteArray()

func replay_active()->bool:
	return not _playback.is_empty()

func sample(r)->Dictionary:
	if not r.ghost_enabled or r.state!="combat" or _playback.is_empty() or r.hero!=_hero or r.difficulty!=_mode or r.world.run_seed!=_seed: return {}
	return _sample_entry(_playback,r.hero,stage_of(r),r.elapsed)

static func _point(frames:PackedByteArray,offset:int)->Vector2:
	return Vector2(frames.decode_s32(offset+4),frames.decode_s16(offset+8))/POS_SCALE

static func _sample_entry(entry:Dictionary,hero:int,stage:int,elapsed:float)->Dictionary:
	var ms:=elapsed*1000.0
	if not is_finite(ms) or ms<0 or ms>float(entry.duration)+.01: return {}
	var data:PackedByteArray=entry.frames
	var count:=data.size()/FRAME
	# Upper-bound lookup selects the new stage for equal-time boundary
	# samples. Playback stays synchronized even if the player is ahead.
	var lo:=0
	var hi:=count
	while lo<hi:
		var mid:=(lo+hi)/2
		if float(data.decode_u32(mid*FRAME))<=ms+.01: lo=mid+1
		else: hi=mid
	var offset:=maxi(0,lo-1)*FRAME
	if lo==0 or data.decode_u8(offset+10)!=stage: return {}
	var flags:=data.decode_u8(offset+11)
	var pos:=_point(data,offset)
	if lo<count:
		var other:=lo*FRAME
		if data.decode_u8(other+10)==stage and (data.decode_u8(other+11)&FLAG_BREAK)==0:
			var a:=float(data.decode_u32(offset))
			var b:=float(data.decode_u32(other))
			if b>a: pos=pos.lerp(_point(data,other),clampf((ms-a)/(b-a),0.0,1.0))
	return {"pos":pos,"hero":hero,"face":1 if flags&FLAG_FACE else -1,
		"pose":POSES[flags&7],"stage":stage,"time":elapsed,"altered":(flags&FLAG_ALTERED)!=0}

static func _valid_frames(data:PackedByteArray,duration:int,hero:int=-1)->bool:
	return _valid_prefix(data,duration,FINAL_STAGE,hero) and duration>0

# Checkpoint prefixes may stop at any entrance/portal; they do not have to
# be full wins, but must have valid entry cuts, clock, and hero-specific flags.
static func _valid_prefix(data:PackedByteArray,duration:int,last_stage:int,hero:int=-1)->bool:
	if last_stage<0 or last_stage>FINAL_STAGE or duration<0 or duration>roundi(MAX_SECONDS*1000.0) or data.size()<(last_stage+1)*FRAME or data.size()%FRAME!=0 or data.size()>MAX_FRAMES*FRAME: return false
	var previous_time:=-1
	var previous_stage:=-1
	for offset:int in range(0,data.size(),FRAME):
		var time:=int(data.decode_u32(offset))
		var stage:=int(data.decode_u8(offset+10))
		var flags:=int(data.decode_u8(offset+11))
		var cut:=(flags&FLAG_BREAK)!=0
		if stage>last_stage or time>duration or time<previous_time or (flags&7)>=POSES.size() or (flags&(~63))!=0: return false
		if hero>=0 and hero!=Stats.HUMAN and (flags&FLAG_ALTERED)!=0: return false
		if stage!=previous_stage:
			if stage!=previous_stage+1 or not cut or (previous_stage>=0 and time!=previous_time): return false
		elif time==previous_time or time-previous_time>500: return false
		var point:=_point(data,offset)
		if point.x<0 or point.x>100000.0 or point.y< -500.0 or point.y>3000.0: return false
		if offset==0 and time!=0: return false
		previous_time=time
		previous_stage=stage
	return previous_stage==last_stage and previous_time==duration

static func _within_world(frames:PackedByteArray,world)->bool:
	var swamp_width:float=_chapter().LENGTH
	for offset:int in range(0,frames.size(),FRAME):
		var stage:=frames.decode_u8(offset+10)
		if stage>FINAL_STAGE: return false
		var x:=float(frames.decode_s32(offset+4))/POS_SCALE
		var extent: float = swamp_width if stage==FINAL_STAGE else world.width(stage)
		if stage==2:
			extent+=preload("res://game/boss_phases.gd").EXTRA_WIDTH-world.crossing(2).widening
		if x>extent+.13: return false
	return true

static func _read(path:String,hero:int,mode:int)->Dictionary:
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file: return {}
	var length:=file.get_length()
	if length<HEADER+FRAME*(FINAL_STAGE+1)+DIGEST or length>MAX_BYTES: return {}
	var raw:=file.get_buffer(length)
	file.close()
	if raw.size()!=length or raw.decode_u32(0)!=MAGIC or raw.decode_u16(4)!=FORMAT or raw.decode_u8(6)!=hero or raw.decode_u8(7)!=mode or raw.decode_u32(56)!=MAP_REVISION: return {}
	var count:=int(raw.decode_u32(20))
	if count<FINAL_STAGE+1 or count>MAX_FRAMES or HEADER+count*FRAME+DIGEST!=length: return {}
	if _sha(raw.slice(0,length-DIGEST))!=raw.slice(length-DIGEST): return {}
	var seed:=raw.decode_u64(8)
	var duration:=int(raw.decode_u32(16))
	var frames:=raw.slice(HEADER,length-DIGEST)
	if seed<0 or not _valid_frames(frames,duration,hero): return {}
	return {"seed":seed,"duration":duration,"map":raw.slice(24,56),"frames":frames}

func _save(hero:int,mode:int,entry:Dictionary)->bool:
	var dir:=ProjectSettings.globalize_path(directory)
	if DirAccess.make_dir_recursive_absolute(dir)!=OK: return false
	var raw:=PackedByteArray()
	raw.resize(HEADER)
	raw.encode_u32(0,MAGIC)
	raw.encode_u16(4,FORMAT)
	raw.encode_u8(6,hero)
	raw.encode_u8(7,mode)
	raw.encode_u64(8,entry.seed)
	raw.encode_u32(16,entry.duration)
	raw.encode_u32(20,entry.frames.size()/FRAME)
	for i:int in DIGEST: raw[24+i]=entry.map[i]
	raw.encode_u32(56,MAP_REVISION)
	raw.append_array(entry.frames)
	raw.append_array(_sha(raw))
	var path:=ProjectSettings.globalize_path(_path(hero,mode))
	var temp:=path+".tmp"
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if not file: return false
	file.store_buffer(raw)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	# Validate the complete replacement in its temporary name first. On
	# any error leave the previously usable best-run file exactly intact.
	if ok: ok=not _read(temp,hero,mode).is_empty()
	if ok: ok=DirAccess.rename_absolute(temp,path)==OK
	if not ok: DirAccess.remove_absolute(temp)
	return ok
