extends SceneTree
## Prints a compact driving table (no pass/fail) so a change can be compared with
## its baseline: godot --headless --path . --script res://tools/measure_driving.gd
const T=preload("res://scripts/truck.gd")
const DT:float=1.0/30.0
class Road extends Node:
	var total_length:float=20000.0
	var region_id:int=0
	var grade:float=0.0
	func pose(s:float,_branch:int=0)->Dictionary:
		var f:=Vector3(0,grade,-1).normalized()
		return {"position":Vector3(0,s*grade,-s),"forward":f,"right":Vector3.RIGHT,"slope":grade,"width":9.0,"surface":"concrete","friction":1.0}
func _initialize()->void: call_deferred("_run")
func _run()->void:
	var w:=Road.new();root.add_child(w)
	print("truck cargo | 0-30 0-50 km/h s | top km/h | 6% / 9.5% / 15% climb km/h | coast 60-30 s | -8% roll km/h after 40s | L/100 use%/km")
	for m in 3:
		for full in [0.0,1.0]:
			var t:=T.new();root.add_child(t)
			var kg:float=float(T.SPECS[m].capacity)*full
			w.grade=0.0;t.setup(w,m,{},kg);t.road_sim_enabled=false
			var t30:=-1.0;var t50:=-1.0;var top:=0.0
			for i in 1800:
				t.step(DT,1,0,0,false)
				if t30<0 and t.speed_mps*3.6>=30:t30=(i+1)*DT
				if t50<0 and t.speed_mps*3.6>=50:t50=(i+1)*DT
				top=maxf(top,t.speed_mps*3.6)
			var use:float=(100.0-t.fuel)/(t.distance_m/1000.0)
			var climbs:Array=[]
			for g in [0.06,0.095,0.15]:
				w.grade=g;t.reset_at(50.0);t.speed_mps=8.0;t.fuel=100.0
				for i in 1500:t.step(DT,1,0,0,false)
				climbs.append("%.0f(g%s)"%[t.speed_mps*3.6,t.gear])
			w.grade=0.0;t.reset_at(50.0);t.speed_mps=60.0/3.6;var c:=0.0
			while t.speed_mps*3.6>30.0 and c<120:t.step(DT,0,0,0,false);c+=DT
			w.grade=-0.08;t.reset_at(50.0);t.speed_mps=30.0/3.6
			for i in 1200:t.step(DT,0,0,0,false)
			print("%d %4d | %.1f %.1f | %.0f | %s | %.1f | %.0f(g%s) | %.2f"%[m,kg,t30,t50,top," ".join(climbs),c,t.speed_mps*3.6,t.gear,use])
			t.free()
	quit()
