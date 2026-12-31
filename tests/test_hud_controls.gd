extends SceneTree
const UI = preload("res://scripts/game_ui.gd")
func _initialize():
	call_deferred("_run")
func _touch(ui,index,position,pressed):
	var ev=InputEventScreenTouch.new()
	ev.index=index
	ev.pressed=pressed
	ev.position=position
	ui._input(ev)
func _drag(ui,index,position,relative):
	var ev=InputEventScreenDrag.new()
	ev.index=index
	ev.position=position
	ev.relative=relative
	ui._input(ev)
func _run():
	var ui=UI.new()
	root.add_child(ui)
	for left_handed in [false,true]:
		for size_index in range(3):
			for steering_mode in [0,1]:
				ui.configure_settings({"steering_mode":steering_mode,"left_handed":left_handed,"button_size":size_index,"button_opacity":2})
				ui.show_hud()
				ui.update_hud({"headlights":true,"action_label":"TAKE BYPASS","action_available":true,"speed_kmh":28.0,"cargo_condition":95.0,"minimap_points":[Vector2(0,0),Vector2(12,20)]})
				await process_frame
				await process_frame
				var layout_rects: Array[Rect2]=[]
				for key in ui._hold_controls:
					var c=ui._hold_controls[key]
					if c.is_visible_in_tree():
						var r=c.get_global_rect()
						assert(r.position.x>=0 and r.position.y>=0 and r.end.x<=960.1 and r.end.y<=540.1, "%s outside viewport: %s"%[key,r])
						assert(r.size.x>=42 and r.size.y>=40)
						layout_rects.append(r)
				for i in range(layout_rects.size()):
					for j in range(i+1,layout_rects.size()):
						assert(not layout_rects[i].intersects(layout_rects[j]),"Touch controls overlap")
				assert(ui._hud["light_button"].status_on)
				assert(ui._hud["action"].text=="TAKE BYPASS")
				var gas=ui._hold_controls["throttle"]
				_touch(ui,1,gas.get_global_rect().get_center(),true)
				assert(ui.throttle==1 and gas.held)
				if steering_mode==0:
					var left=ui._hold_controls["left"]
					_touch(ui,0,left.get_global_rect().get_center(),true)
					assert(ui.steering==-1 and left.held)
				else:
					var center=ui._wheel.get_global_rect().get_center()
					_touch(ui,0,center+Vector2(0,-40),true)
					_drag(ui,0,center+Vector2(40,0),Vector2(40,40))
					assert(ui.steering>0.7 and ui._wheel.engaged)
				_touch(ui,2,Vector2(480,265),true)
				_drag(ui,2,Vector2(500,275),Vector2(20,10))
				assert(ui.consume_camera_drag()==Vector2.ZERO and ui.look_push()==Vector2.ZERO,"A finger on the empty screen must not turn the view")
				_touch(ui,2,Vector2.ZERO,false)
				var stick: Rect2=ui._hold_controls["look"].get_global_rect()
				for blocker in ui._ui_blockers: assert(blocker==ui._hold_controls["look"] or not blocker.is_visible_in_tree() or not blocker.get_global_rect().intersects(stick),"The look stick covers another control")
				var home:=[0]; var count:=func(): home[0]+=1
				ui.look_home.connect(count)
				_touch(ui,3,stick.get_center(),true); _drag(ui,3,stick.get_center()+Vector2(60,0),Vector2(60,0))
				assert(ui.look_push().is_equal_approx(Vector2.RIGHT) and ui.throttle==1)
				_touch(ui,3,Vector2.ZERO,false); assert(ui.look_push()==Vector2.ZERO)
				_touch(ui,3,stick.get_center(),true); _touch(ui,3,Vector2.ZERO,false); assert(home[0]==0)
				_touch(ui,3,stick.get_center(),true); _touch(ui,3,Vector2.ZERO,false); assert(home[0]==1,"A double tap looks at the road again")
				ui.look_home.disconnect(count)
				_touch(ui,0,Vector2.ZERO,false)
				_touch(ui,1,Vector2.ZERO,false)
				assert(ui.steering==0 and ui.throttle==0 and not gas.held)
	# OS cancellation of one pointer should not release another active pedal.
	ui.configure_settings({"steering_mode":1, "button_opacity":2})
	ui.show_hud()
	await process_frame
	await process_frame
	var throttle_center=ui._hold_controls["throttle"].get_global_rect().get_center()
	var brake_center=ui._hold_controls["brake"].get_global_rect().get_center()
	_touch(ui,0,throttle_center,true)
	_touch(ui,1,brake_center,true)
	assert(ui.throttle==1.0 and ui.brake==1.0)
	var cancel:=InputEventScreenTouch.new()
	cancel.index=0
	cancel.canceled=true
	ui._input(cancel)
	assert(ui.throttle==0.0 and ui.brake==1.0)
	# App pause/focus loss clears every active touch and pending camera delta.
	_touch(ui,2,Vector2(480,260),true)
	_drag(ui,2,Vector2(500,280),Vector2(20,20))
	ui.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(ui.throttle==0.0 and ui.brake==0.0 and ui.steering==0.0 and not ui.handbrake)
	assert(ui.consume_camera_drag()==Vector2.ZERO and ui._touch_holds.is_empty())
	assert(not ui._hold_controls["brake"].held)
	# Resume with fresh fingers only; suspend_input also must release all holds.
	_touch(ui,3,throttle_center,true)
	assert(ui.throttle==1.0)
	ui.suspend_input()
	assert(ui.throttle==0.0 and not ui._hold_controls["throttle"].held)
	_touch(ui,3,throttle_center,false)
	# A second finger can press one-shot controls while the first holds the gas.
	for left_handed in [false,true]:
		for size_index in range(3):
			for steering_mode in [0,1]:
				ui.configure_settings({"steering_mode":steering_mode,"left_handed":left_handed,"button_size":size_index})
				ui.show_hud()
				ui.update_hud({"rpm":1430.0,"redline":2700.0,"gear":"3","speed_kmh":41.0,"action_available":true})
				await process_frame
				await process_frame
				var counts:={"camera":0,"pause":0,"lights":0,"horn":0,"recover":0,"action":0,"D":0,"N":0,"R":0}
				var bump=func(key): counts[key]+=1
				var links=[[ui.camera_requested,bump.bind("camera")],[ui.pause_requested,bump.bind("pause")],[ui.headlights_requested,bump.bind("lights")],[ui.horn_requested,bump.bind("horn")],[ui.recover_requested,bump.bind("recover")],[ui.action_requested,bump.bind("action")],[ui.drive_mode_requested,bump]]
				for link in links: link[0].connect(link[1])
				_touch(ui,0,ui._hold_controls["throttle"].get_global_rect().get_center(),true)
				var rects: Array[Rect2]=[]
				for key in ui._hold_controls: if ui._hold_controls[key].is_visible_in_tree(): rects.append(ui._hold_controls[key].get_global_rect())
				for key in ui._tap_controls:
					var rect=ui._tap_controls[key].get_global_rect()
					assert(rect.size.x>=63.9 and rect.size.y>=63.9,"%s is smaller than 48 dp"%key)
					assert(Rect2(0,0,960.1,540.1).encloses(rect),"%s is off screen"%key)
					for other in rects: assert(not rect.intersects(other),"%s overlaps another control"%key)
					rects.append(rect)
					_touch(ui,1,rect.get_center(),true)
					assert(ui.throttle==1.0,"gas must stay pressed while %s is tapped"%key)
					_touch(ui,1,rect.get_center(),false)
				for key in counts: assert(counts[key]==1,"%s fired %d times"%[key,counts[key]])
				for link in links: link[0].disconnect(link[1])
				_touch(ui,0,Vector2.ZERO,false)
				assert(ui._hud["gear"].text=="3" and ui._hud["rpm"].text=="1430 RPM" and ui._hud["gauge"].redline==2700.0)
	# Pedals plus D / N / R.
	const P=preload("res://scripts/drive_input.gd")
	assert(P.pedals("D",1,0,0,false)=={"throttle":1.0,"brake":0.0,"handbrake":false})
	assert(P.pedals("N",1,0,5,false).throttle==0.0)
	assert(P.pedals("R",1,0,0,false).brake==1.0,"gas in R drives back")
	assert(P.pedals("R",0,1,-3,false)=={"throttle":1.0,"brake":0.0,"handbrake":false},"brake slows a truck that rolls back")
	assert(P.pedals("D",0,1,0,false).handbrake and P.pedals("D",0,1,0,false).brake==0.0,"brake never turns into reverse")
	assert(not P.can_change("R",5) and not P.can_change("D",-5) and P.can_change("N",20))
	print("DRIVING_HUD_LAYOUT_POINTERS_OK")
	quit()
