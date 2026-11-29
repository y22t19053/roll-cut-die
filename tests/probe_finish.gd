extends SceneTree

const Rooms = preload("res://scripts/relay/relay_rooms.gd")


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var rooms = Rooms.new()
	root.add_child(rooms)
	rooms.append_room("straight", 0, "", false, "", 1.0)
	rooms.append_room("straight", 1, "", false, "", 1.0)
	rooms.append_room("i", 0, "", false, "", 1.0)
	for i in 3:
		var r: Node3D = rooms.get_child(i)
		print("PROBE room ", i, " origin=", r.global_position, " plan=", rooms.plan(i), " gantry=", rooms.is_gantry(i))
	print("PROBE starts=", rooms.get("_starts"))
	print("PROBE fwd0=", rooms.crossed_line(Vector3(9.0, 0.05, 0.0), 0, false))
	print("PROBE ret0=", rooms.crossed_line(Vector3(-0.02, 0.05, 0.0), 0, true))
	print("PROBE ret1=", rooms.crossed_line(Vector3(8.98, 0.05, 0.0), 1, true))
	print("PROBE i=", rooms.crossed_line(Vector3(18.0, 0.05, 1.95), 2, false))
	quit(0)
