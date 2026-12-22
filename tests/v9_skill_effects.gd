extends SceneTree
# Drive the actual draw commands, including release vectors left, right and diagonally.
const F=preload("res://game/combat_fx.gd")
class Sampler extends Node2D:
	var visits:=0
	var probes:=0
	func _draw():
		visits+=1
		var point:=Vector2(70,80)
		for i in range(41):
			var t:=float(i)/40.
			for face in [-1,1]:
				F.fury_aura(self,point,face,t,3.8*(1.-t),3.8)
				F.bow_glint(self,point,face,true,t)
				F.bow_glint(self,point,face,false,t)
				var d:=Vector2.from_angle(lerpf(-2.39,2.39,t))*float(face)
				F.volley_arrow(self,point,d*670.)
				F.volley_hit(self,point,d,t)
				F.frost_arrow(self,{"pos":point,"vel":d*670.},[],0.)
				probes+=6
			for width in [19.,31.]:
				F.root_feet(self,point,width,t)
				probes+=1
			for frost in [false,true]:
				F.skill_impact(self,point,1.-t,1.,frost)
				F.ground_mark(self,point,96.,t,frost)
				probes+=2
func _initialize():call_deferred("go")
func go():
	var v:=Sampler.new()
	root.add_child(v)
	v.queue_redraw()
	for i in range(3):await process_frame
	var success:=v.visits>0 and v.probes>=738
	print("v9 skill effects: ",v.probes," drawing probes / ",v.visits," canvas callbacks; no simulation ticks")
	v.queue_free()
	await process_frame
	quit(0 if success else 1)
