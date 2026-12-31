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
				assert(ui.consume_camera_drag()==Vector2(20,10))
				_touch(ui,2,Vector2.ZERO,false)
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
	print("DRIVING_HUD_LAYOUT_POINTERS_OK")
	quit()
