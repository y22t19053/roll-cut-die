extends RefCounted
## Every spawn goes through one question: is this point on a deck?
##
## The save file is the one input the game cannot control. A run written by an
## older build can name a coordinate that used to be a room; loading it used to
## hand the player that point unchanged, which is a landing in the dark. The
## guard is deck_clamp(), and this module pins both halves of it: the pure
## clamp, and a real scene loaded from a deliberately broken save.

const Rooms = preload("res://scripts/relay/relay_rooms.gd")
const Save = preload("res://scripts/relay/relay_save.gd")
const RELAY := "res://scenes/relay/run.tscn"


static func run(h, tree = null) -> void:
	h.begin("transition_guard")
	if tree == null:
		h.ok("a tree is available for the spawn test", false)
		return

	var rooms := Rooms.new()
	tree.root.add_child(rooms)
	for i in 3:
		rooms.append_room("straight", i, "", false, "", 1.0)
	# The backlot is a place with an edge, not an infinite coordinate: the deck
	# test has to say yes on the plate, no in the dark, and the finish test has to
	# read the painted plane instead of a circle around a point.
	h.ok("the middle of a deck is on deck", rooms.on_deck(Vector3(4.5, 0.05, 0.0)))
	h.ok("the landing outside the crew door is not a deck",
		not rooms.on_deck(Vector3(1.6, 0.05, -4.4)))
	h.ok("the far side of a seam is still a deck", rooms.on_deck(Vector3(9.0, 0.05, 1.0)))
	h.ok("a body over the forward line has crossed it",
		rooms.crossed_line(Vector3(9.02, 0.05, 0.0), 0, false))
	h.ok("a body a metre short has not crossed it",
		not rooms.crossed_line(Vector3(7.6, 0.05, 0.0), 0, false))
	h.ok("a body beside the gate has not crossed it",
		not rooms.crossed_line(Vector3(9.02, 0.05, 2.4), 0, false))
	h.ok("the return line is the near mouth",
		rooms.crossed_line(Vector3(-0.02, 0.05, 0.0), 0, true))
	var east := rooms.deck_clamp(Vector3(9999.0, 0.0, 0.0))
	h.eq("far east belongs to the last deck", rooms.room_at(east), 2)
	var east_local: Vector3 = (rooms.get_child(2) as Node3D).to_local(east)
	h.ok("far east is clamped inside the last deck",
		east_local.x >= 0.0 and east_local.x <= Rooms.LENGTH and absf(east_local.z) <= 2.56)
	var west := rooms.deck_clamp(Vector3(-9999.0, 0.0, 50.0))
	h.eq("far west belongs to the first deck", rooms.room_at(west), 0)
	var west_local: Vector3 = (rooms.get_child(0) as Node3D).to_local(west)
	h.ok("far west is clamped inside the first deck",
		west_local.x >= 0.0 and west_local.x <= Rooms.LENGTH and absf(west_local.z) <= 2.56)
	h.near("a clamped spawn sits at deck height", east.y, 0.05, 0.02)
	rooms.queue_free()
	await tree.process_frame

	# A 12-set save (the older build's length) with an out-of-world anchor.
	Save.save_path = "user://rcd/test_transition_guard.json"
	var sets: Array = []
	for i in 12:
		sets.append({"kind": "straight", "variant": i % 2, "mod": "", "final": false, "event": ""})
	var broken := {
		"version": 2,
		"at": {"x": 9999.0, "z": 0.0, "room": 11, "facing": 0.0},
		"segments": sets, "seed": 1341, "difficulty": 0, "required_passes": 2, "room_pass": 0,
		"mark_stock": 6, "cut_stock": 3, "tracks": [], "track_ranges": [],
		"act": 0, "prologue": 0, "tutorial": -1, "tut_next": 0,
	}
	Save.save_run(broken)
	var RelayRun = load("res://scripts/relay/relay_run.gd")
	RelayRun.pending_resume = Save.load_run()
	var packed = load(RELAY)
	h.ok("relay scene loads", packed != null)
	if packed == null:
		Save.clear()
		Save.save_path = Save.PATH
		RelayRun.pending_resume = {}
		return
	var inst: Node = (packed as PackedScene).instantiate()
	tree.root.add_child(inst)
	await tree.process_frame
	await tree.process_frame
	h.ok("the broken run instantiates", is_instance_valid(inst))
	if is_instance_valid(inst):
		h.eq("a twelve-set save rebuilds twelve rooms", (inst.get("segments") as Array).size(), 12)
		var pnode: Node3D = inst.get("player")
		var pos: Vector3 = pnode.global_position
		var bay: int = int(inst.get_node("Rooms").room_at(pos))
		var room: Node3D = inst.get_node("Rooms").get_child(clampi(bay, 0, inst.get_node("Rooms").bays() - 1))
		var local: Vector3 = room.to_local(pos)
		var on_deck := local.x >= -0.01 and local.x <= Rooms.LENGTH + 0.01 and absf(local.z) <= 2.61
		h.ok("an out-of-world save anchor lands on a deck, not in the dark", on_deck)
		h.near("the recovered spawn sits at deck height", pos.y, 0.05, 0.02)
		h.ok("the recovered room index is real", bay >= 0 and bay < int(inst.get_node("Rooms").bays()))
		inst.queue_free()
		await tree.process_frame

	RelayRun.pending_resume = {}
	Save.clear()
	Save.save_path = Save.PATH
	await tree.process_frame
