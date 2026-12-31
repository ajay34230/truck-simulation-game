extends SceneTree
## P05.8a to P05.8c: the driver's hands stay on the rim at every angle, go to lever and horn and come back.
var failed: int = 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS ",label)
	else: failed += 1; print("FAIL ",label)
func _initialize() -> void: call_deferred("_run")
## Distance of the middle finger's root to the tube of the rim, in the plane of the wheel and across it.
func _to_rim(hands: CabinHands, hand: int) -> float:
	var arm: Dictionary = hands._arms[hand]; var bones: Skeleton3D = arm.bones
	var p: Vector3 = hands._hub().affine_inverse()*((arm.root as Node3D).transform*bones.get_bone_global_pose(arm.index.Middle_Proximal).origin)
	return Vector2(Vector2(p.x,p.y).length()-CabinHands.RIM,p.z).length()
func _turn_to(hands: CabinHands, turn: float, from: float) -> void:
	for i in 60: hands.update(0.02,lerpf(from,turn,minf(1.0,i/30.0)),"1",false)
func _run() -> void:
	for side: float in [1.0,-1.0]:
		var word: String = "wheel on the %s: "%("right" if side>0.0 else "left"); var hands := CabinHands.new(); root.add_child(hands); hands.setup(Vector3(0.42*side,-0.4,-0.65),Vector3(0.05*side,-0.6,-0.4),side,1)
		var worst: float = 0.0; var loose: Array = []; var before: float = 0.0
		for step in 41:
			var turn: float = -1.8+step*0.09; _turn_to(hands,turn,before); before = turn
			for h in 2:
				if hands._arms[h].at in [CabinHands.ON_RIM,CabinHands.PALM]:
					var far: float = _to_rim(hands,h); worst = maxf(worst,far)
					if far>0.075: loose.append([snappedf(turn,0.01),h,snappedf(far,0.001)])
		check(loose.is_empty(),word+"hands stay on the rim at every angle (%.0f mm at most) %s"%[worst*1000.0,loose])
		_turn_to(hands,1.6,0.0); check(hands._arms[hands.outer()].at==CabinHands.PALM and hands._arms[hands.inner()].at==CabinHands.LEVER,word+"a big turn is made with the open palm of the door side")
		_turn_to(hands,0.0,1.6); check(hands._arms[0].at==CabinHands.ON_RIM and hands._arms[1].at==CabinHands.ON_RIM,word+"then both hands are back")
		hands.update(0.02,0.0,"2",false); var top: float = 0.0
		for i in 32: hands.update(0.02,0.0,"2",false); top = maxf(top,hands.lever)
		check(hands._arms[hands.inner()].at==CabinHands.LEVER and hands._arms[hands.outer()].at==CabinHands.ON_RIM and top>0.8,word+"the inner hand changes the gear, the other one steers")
		for i in 60: hands.update(0.02,0.0,"2",false)
		check(hands._arms[hands.inner()].at==CabinHands.ON_RIM and hands.lever==0.0 and _to_rim(hands,hands.inner())<0.075,word+"and goes back to the rim")
		for i in 30: hands.update(0.02,0.0,"2",true)
		check(hands._arms[hands.outer()].at==CabinHands.HORN and hands._arms[hands.inner()].at==CabinHands.ON_RIM,word+"the door side presses the horn")
		# No jump: a wrist never moves faster than a quick arm, 3.5 m a second.
		var last: Vector3 = hands._arms[0].root.position; var last2: Vector3 = hands._arms[1].root.position; var quick: float = 0.0
		for i in 400:
			hands.update(0.02,sin(i*0.05)*1.8,"3" if i>120 else "2",i%130>100)
			quick = maxf(quick,maxf(last.distance_to(hands._arms[0].root.position),last2.distance_to(hands._arms[1].root.position))/0.02); last = hands._arms[0].root.position; last2 = hands._arms[1].root.position
		check(quick<3.5,word+"every move is smooth (%.1f m/s at most)"%quick)
		var arm: Dictionary = hands._arms[0]; var b: Skeleton3D = arm.bones; var elbow: Vector3 = b.get_bone_global_pose(arm.index.UpperArm).origin
		check(absf(elbow.distance_to(b.get_bone_global_pose(arm.index.Forearm).origin)-CabinHands.FORE)<0.004 and elbow.is_finite(),word+"the arm keeps its length")
		hands.free()
	print("RESULT %d failed"%failed); quit(1 if failed>0 else 0)
