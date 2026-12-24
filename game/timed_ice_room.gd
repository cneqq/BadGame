extends RefCounted
## Optional time trial in a real, clear ice-gallery alcove. The lower
## terrain is untouched. Its prizes are the SAME ordinary chest/crate,
## relocated once at generation, not a repeatable reward source.
const STAGE := 2
const ACTION := "timed_ice_start"
const RETRY := "timed_ice_retry"
const REACH := 48.0
const LEVEL := 6.0
const DURATION := 5.4
const WARNING := .90
const DEADLINES := [2.05,3.25,4.45]
const THICKNESS := 15.0
const GOAL_WIDTH := 84.0

var layout:Dictionary={}
var phase:="ready"
var started:=0.0
var broken_at:Array[float]=[]
var attempts:=0
var completed:=false

static func install(w,stage:int,s:Dictionary)->void:
	if stage!=STAGE or posmod(hash([w.run_seed,"timed-ice-presence-v1"]),3)==0: return
	var staged_supply:Dictionary={}
	for scene:Dictionary in s.get("waysides",[]):
		if scene.has("supply_id"): staged_supply[scene.supply_id]=true
	var target:Dictionary={}
	for k in ["chest","crate"]:
		for obj:Dictionary in s.loot:
			if obj.kind!=k or obj.get("bridge_prize",false) or obj.get("indoor",false) or obj.has("cache") or obj.has("secret") or obj.has("key_cache") or obj.has("plains_poi"): continue
			if obj.id==s.get("fork",{}).get("reward_id",-1) or staged_supply.has(obj.id): continue
			if absf(obj.foot.y-w.floor_y_at(stage,obj.foot.x))>.05: continue
			target=obj
			break
		if not target.is_empty():break
	if target.is_empty(): return
	var occupied:Array=s.rocks+s.scaffolds+s.ladders
	if s.has("ice_bridge"): occupied.append(s.ice_bridge.rect)
	if s.has("ice_slide"): occupied.append(s.ice_slide.rect)
	for p:Dictionary in s.props:
		occupied.append(Rect2(p.x-p.w*.5,p.y-p.h,p.w,p.h))
	for site:Dictionary in s.get("waysides",[]):
		occupied.append(site.bounds)
	for obj:Dictionary in s.loot:
		if obj==target:continue
		var sz:Vector2=w.LootProps.SIZES.get(obj.kind,Vector2(45,46))
		occupied.append(Rect2(obj.foot-Vector2(sz.x*.5+16,sz.y+8),sz+Vector2(32,8)))
	for spawn:Array in s.enemies:
		occupied.append(Rect2(spawn[1]-44,spawn[2]-88,88,88))
	var sites:Array[Dictionary]=[]
	var old_fork:Dictionary=s.get("fork",{})
	for i in range(s.terrain.sections.size()-1):
		var section:Dictionary=s.terrain.sections[i]
		var span:float=section.finish-section.start
		if span<320.0: continue
		for dir:int in [-1,1]:
			var anchor:float=section.start if dir>0 else section.finish
			var lever:=Vector2(anchor-dir*37.0,w.FLOOR)
			var panels:Array[Rect2]=[]
			for j in 3:
				var x:=anchor+dir*(40.0+84.0*j)
				var width:=72.0 if j==2 else 68.0
				panels.append(Rect2(x-width*.5,w.FLOOR-56.0*(j+1),width,THICKNESS))
			var goal:=Rect2(anchor+dir*300.0-GOAL_WIDTH*.5,w.FLOOR-196.0,GOAL_WIDTH,THICKNESS)
			var area:=Rect2(minf(lever.x-38,goal.position.x-32),goal.position.y-76,
				maxf(lever.x+38,goal.end.x+32)-minf(lever.x-38,goal.position.x-32),w.FLOOR+200.0-goal.position.y+76)
			# Preserve the existing fork, fragile terrace, skating lip and
			# every old geometry/prop/spawn. The original ground stays walkable.
			if not old_fork.is_empty() and area.position.x<old_fork.right+42 and area.end.x>old_fork.left-42:continue
			if area.end.x>s.crossing.left-370.0:continue
			if area.position.x<w.Ice.ROOMS_FROM:continue
			var clear:=true
			for r:Rect2 in occupied:
				if area.intersects(r):clear=false;break
			if not clear:continue
			for dx:float in [-28,0,28]:
				if absf(w.floor_y_at(stage,lever.x+dx)-lever.y)>.05:clear=false;break
			if not clear:continue
			for d:Rect2 in panels+[goal]:
				for n in range(ceili(d.size.x/8.0)+1):
					var px:=minf(d.end.x,d.position.x+n*8.0)
					var floor:float=w.floor_y_at(stage,px)
					if floor<d.end.y+8.0 or (d==goal and floor-d.position.y<104.0):
						clear=false;break
				if not clear:break
			if not clear:continue
			var foot:=Vector2(goal.get_center().x,goal.position.y)
			sites.append({"lever":lever,"goal":goal,"panels":panels,"bounds":area,
				"direction":dir,"reward_foot":foot,"reward_id":target.id,"section":i})
	if sites.is_empty():return
	var site:Dictionary=sites[posmod(hash([w.run_seed,"timed-ice-site-v1"]),sites.size())]
	target.foot=site.reward_foot
	target.timed_room=true
	s.scaffolds.append(site.goal)
	s.timed_room=site
	w._add_light(s,site.lever.x,site.lever.y-29.0,115.0,Color("#facb8c"))
	w._add_light(s,site.reward_foot.x,site.reward_foot.y-35.0,136.0,Color("#a4dfef"))

func reset()->void:
	layout={}
	phase="ready"
	started=0.0
	broken_at=[]
	attempts=0
	completed=false

func enter(site:Dictionary)->void:
	if layout==site:return
	reset()
	layout=site
	if not layout.is_empty():broken_at=[-1.0,-1.0,-1.0]

func goal_reached()->bool: return completed

func solid_panels()->Array[Rect2]:
	var result:Array[Rect2]=[]
	if layout.is_empty():return result
	for i in broken_at.size():
		if broken_at[i]<0.0:result.append(layout.panels[i])
	return result

func contains_deck(rect:Rect2)->bool:
	return not layout.is_empty() and (rect==layout.goal or rect in layout.panels)

func remaining(now:float)->float:
	return maxf(0.0,DURATION-(now-started)) if phase=="active" else 0.0

func _near(r)->bool:
	if layout.is_empty() or r.stage!=STAGE or r.state!="combat" or r.hp<=0 or not r.grounded or r.climbing or r.dropping_through or r.diving or r.night_controls_locked() or r.gear_dash_active() or r.elapsed<r.next_jump or r.archer_release>0.0 or r.archer_plant>0.0: return false
	var d:Vector2=r.p-layout.lever
	return absf(d.x)<=REACH and absf(d.y)<=LEVEL and r.clear_line(r.p-Vector2(0,30),layout.lever-Vector2(0,20))

func _safe_restore(r)->bool:
	for d:Rect2 in layout.panels:
		if d.grow(3).intersects(Rect2(r.p-Vector2(r.PLAYER_HALF,r.PLAYER_HEIGHT),Vector2(r.PLAYER_HALF*2,r.PLAYER_HEIGHT))):return false
		for e:Dictionary in r.foes:
			if e.hp>0 and d.grow(3).intersects(Rect2(Vector2(e.x-24,e.y-72),Vector2(48,72))):return false
	return true

# Success stays unlocked for the whole run. If a player leaves an
# unopened prize (or a full-inventory potion) on the goal, the same lever
# can rebuild a return path; it never creates another prize.
func retry_pending(r)->bool:
	if layout.is_empty() or phase not in ["failed","success"]:return false
	if not completed:return phase=="failed"
	for obj:Dictionary in r.loot.objects:
		if obj.id==layout.reward_id and obj.get("timed_room",false):
			return obj.state=="ready" or obj.get("potion_ready",false)
	return false

func action(r)->String:
	if not _near(r):return ""
	if phase=="ready":return ACTION
	if retry_pending(r) and _safe_restore(r):return RETRY
	return ""

func use(r)->bool:
	var cmd:=action(r)
	if cmd.is_empty():return false
	if phase in ["failed","success"]:
		broken_at=[-1.0,-1.0,-1.0]
		r._refresh_combat_geometry()
	phase="active"
	started=r.elapsed
	attempts+=1
	r.audio_cue.emit("rung")
	return true

func _on_goal(r)->bool:
	if not r.grounded or r.climbing or r.dropping_through:return false
	var d:Rect2=layout.goal
	return absf(r.p.y-d.position.y)<.06 and r.p.x>=d.position.x and r.p.x<=d.end.x

func step(r)->void:
	if layout.is_empty() or r.stage!=STAGE or (phase!="active" and phase!="success"):return
	var age:float=r.elapsed-started
	var removed:Array[Rect2]=[]
	# Arrival is checked on actual support at the end of the physical step.
	# Timeout never unlocks the old reward from a lower shelf or from air.
	if phase=="active":
		if age<=DURATION+.000001 and _on_goal(r):
			phase="success"
			completed=true
			r.audio_cue.emit("tap")
		elif age>=DURATION-.000001 or r.p.x<layout.bounds.position.x-80 or r.p.x>layout.bounds.end.x+80:
			phase="failed"
	for i in broken_at.size():
		if broken_at[i]>=0.0:continue
		if phase=="failed" or age>=DEADLINES[i]-.000001:
			broken_at[i]=r.elapsed
			removed.append(layout.panels[i])
	if not removed.is_empty():
		r._refresh_combat_geometry()
		for d:Rect2 in removed:r.timed_support_removed(d)
		r.audio_cue.emit("hit")

func snapshot(now:float)->Dictionary:
	if layout.is_empty():return {}
	return {"layout":layout,"phase":phase,"left":remaining(now),"age":now-started,"attempts":attempts,
		"duration":DURATION,"goal_reached":goal_reached()}

func panel_states(now:float)->Array[Dictionary]:
	var states:Array[Dictionary]=[]
	if layout.is_empty():return states
	var age:=now-started
	for i in broken_at.size():
		var state:="idle"
		var t:=0.0
		if broken_at[i]>=0.0:
			state="broken"
			t=maxf(0.0,now-broken_at[i])
		elif (phase=="active" or phase=="success") and age>=DEADLINES[i]-WARNING:
			state="crack"
			t=age-DEADLINES[i]+WARNING
		states.append({"rect":layout.panels[i],"phase":state,"age":t,"duration":WARNING})
	return states
