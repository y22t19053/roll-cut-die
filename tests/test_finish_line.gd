extends RefCounted
## The finish line has one job and several ways to fail it.
##
## It failed in the field twice over: a body standing on the tape was refused
## (the room index flips at the wall, so a test that stopped dead at the paint
## never saw the body that had stepped over it), and a body that covered the
## whole band inside one tick was never sampled at all.
##
## This module pins the plane itself: where it is, how wide it is, which side
## counts, how it reads after the crew turns the set, and that the swept test
## answers for a tick that jumps the band. The run-level half — one crossing,
## one advance, no leftover after a cut — is pinned in test_relay_link.

const Rooms = preload("res://scripts/relay/relay_rooms.gd")

const EXIT_X := 9.0
const DECK_Y := 0.05


static func run(h, tree = null) -> void:
	h.begin("finish_line")
	if tree == null:
		h.ok("a tree is available", false)
		return
	var rooms := Rooms.new()
	tree.root.add_child(rooms)
	# Three decks, so "past the seam" is a real place with a floor: the bug only
	# exists because the next bay is walkable.
	rooms.append_room("straight", 0, "", false, "", 1.0)
	rooms.append_room("straight", 1, "", false, "", 1.0)
	rooms.append_room("i", 0, "", false, "", 1.0)

	var forward := Vector3(EXIT_X, DECK_Y, 0.0)
	# 1. A walk up the middle of the gate crosses.
	h.ok("a body over the paint has crossed",
		rooms.crossed_line(forward, 0, false))
	# 2. Standing exactly on the paint counts. This is the field report: the
	#    centre is on the line the wall is drawn on.
	h.ok("standing on the line counts as crossed",
		rooms.crossed_line(Vector3(EXIT_X, DECK_Y, 0.0), 0, false))
	# 3. A body whose centre has stepped past the wall is still on the line: the
	#    deck on the far side belongs to the next room and must not un-finish it.
	h.ok("a body a step past the paint still counts",
		rooms.crossed_line(Vector3(EXIT_X + 0.5, DECK_Y, 0.0), 0, false))
	# 4. But not forever: two metres into the next bay is not the line any more.
	h.ok("a body well past the paint is not standing on it",
		not rooms.crossed_line(Vector3(EXIT_X + 2.0, DECK_Y, 0.0), 0, false))
	# 5. Nothing fires before the body reaches the tape.
	h.ok("a body short of the paint has not crossed",
		not rooms.crossed_line(Vector3(EXIT_X - 0.9, DECK_Y, 0.0), 0, false))
	# 6. Side of the gate: same x, outside the painted span.
	h.ok("passing beside the gate does not cross it",
		not rooms.crossed_line(Vector3(EXIT_X, DECK_Y, 2.4), 0, false))
	# 7. The gate edge: the painted span is 2.62 and the body extends it by its
	#    radius, so jamb + a shoulder still counts and a body width beyond does not.
	h.ok("a shoulder at the jamb counts",
		rooms.crossed_line(Vector3(EXIT_X, DECK_Y, 2.62 * 0.5 + 0.25), 0, false))
	h.ok("a body clear of the jamb does not",
		not rooms.crossed_line(Vector3(EXIT_X, DECK_Y, 2.62 * 0.5 + 0.55), 0, false))
	# 8. Height: a body on a crate above the paint is not walking through the gate.
	h.ok("a body above the gate has not crossed",
		not rooms.crossed_line(Vector3(EXIT_X, 1.7, 0.0), 0, false))
	# 9. Return leg: the near mouth of the same deck.
	h.ok("the return line is the near mouth",
		rooms.crossed_line(Vector3(-0.02, DECK_Y, 0.0), 0, true))
	h.ok("the return line refuses the far side",
		not rooms.crossed_line(Vector3(4.5, DECK_Y, 0.0), 0, true))
	h.ok("a step back over the near mouth still counts",
		rooms.crossed_line(Vector3(-0.5, DECK_Y, 0.0), 0, true))
	# 10. A fast tick: both samples outside the band, the segment through it.
	h.ok("a tick that jumps the band still crosses",
		rooms.crossed_between(Vector3(7.4, DECK_Y, 0.0), Vector3(9.9, DECK_Y, 0.0), 0, false))
	h.ok("a tick that jumps beside the gate does not",
		not rooms.crossed_between(Vector3(7.4, DECK_Y, 2.6), Vector3(9.9, DECK_Y, 2.6), 0, false))
	h.ok("a return tick that jumps the near band still crosses",
		rooms.crossed_between(Vector3(1.9, DECK_Y, 0.0), Vector3(-0.9, DECK_Y, 0.0), 0, true))
	# 11. Diagonal: the crossing point is interpolated, not taken from an end.
	h.ok("a diagonal tick crosses at the gate",
		rooms.crossed_between(Vector3(8.2, DECK_Y, -1.2), Vector3(9.8, DECK_Y, 0.6), 0, false))
	h.ok("a diagonal tick that enters beside the gate does not",
		not rooms.crossed_between(Vector3(8.2, DECK_Y, 3.0), Vector3(9.8, DECK_Y, 3.6), 0, false))
	# 12. A tick that never reaches the plane is not a crossing.
	h.ok("a tick in front of the line is not a crossing",
		not rooms.crossed_between(Vector3(6.0, DECK_Y, 0.0), Vector3(7.8, DECK_Y, 0.0), 0, false))
	# 13. Narrow gate: the strip set ("i") is 2.1 wide with its exit off centre.
	#     Room 2 starts at world x 18 and its exit sits at local z 1.95.
	var strip := 2
	var strip_room: Node3D = rooms.get_child(strip)
	var strip_exit := strip_room.to_global(Vector3(EXIT_X, DECK_Y, 1.95))
	var strip_mid := strip_room.to_global(Vector3(EXIT_X, DECK_Y, 0.0))
	h.ok("the narrow gate still crosses on its own centre",
		rooms.crossed_line(strip_exit, strip, false))
	h.ok("the narrow gate refuses the old centre line",
		not rooms.crossed_line(strip_mid, strip, false))
	h.ok("the narrow gate still catches a fast tick",
		rooms.crossed_between(strip_room.to_global(Vector3(7.2, DECK_Y, 1.95)),
			strip_room.to_global(Vector3(9.8, DECK_Y, 1.95)), strip, false))
	# 14. Turned set: the crew rotates the deck, so world x means nothing.
	var room: Node3D = rooms.get_child(0)
	room.rotate_y(PI * 0.5)
	var turned := room.to_global(Vector3(EXIT_X, DECK_Y, 0.0))
	h.ok("a turned set still crosses at its own mouth",
		rooms.crossed_line(turned, 0, false))
	h.ok("a turned set does not cross on the old world axis",
		not rooms.crossed_line(Vector3(EXIT_X, DECK_Y, 0.0), 0, false))
	h.ok("a turned set catches a fast tick",
		rooms.crossed_between(room.to_global(Vector3(7.2, DECK_Y, 0.0)),
			room.to_global(Vector3(9.8, DECK_Y, 0.0)), 0, false))
	room.rotate_y(-PI * 0.5)

	rooms.queue_free()
	await tree.process_frame

	# The plane is only half the story: the run has to spend one crossing exactly
	# once. A real scene, driven tick by tick, is the only place that shows it.
	await _run_level(h, tree)


## Drive the real run over its own finish line three ways: standing on it, a
## tick that jumps the band, and a teleport (which must never count).
static func _run_level(h, tree) -> void:
	var Save = load("res://scripts/relay/relay_save.gd")
	var prev_save: String = Save.save_path
	Save.save_path = "user://rcd_finish_line_%s.json" % Crypto.new().generate_random_bytes(6).hex_encode()
	for mode in ["stand", "rush", "teleport"]:
		var packed: PackedScene = load("res://scenes/relay/run.tscn")
		var run = packed.instantiate()
		tree.root.add_child(run)
		await tree.process_frame
		await tree.physics_frame
		run.set_physics_process(false)
		run.player.set_physics_process(false)
		run._prologue = 1
		run.segments[0]["kind"] = "straight"
		run._start_leg(false)
		var rooms = run.get_node("Rooms")
		var ri: int = run.leg_room
		var room: Node3D = rooms.get_child(ri)
		var plan: Dictionary = rooms.plan(ri)
		var gate: Vector3 = plan["exit"]
		var pass0: int = run.room_pass
		var tracks0: int = run.tracks.size()
		run.grace = 99.0
		match mode:
			"stand":
				# Exactly on the paint, then five more ticks without moving.
				run.player.teleport(room.to_global(Vector3(gate.x, gate.y, gate.z)), 0.0)
				for i in 6:
					run._physics_process(1.0 / 60.0)
				h.eq("standing on the line advances one pass", run.room_pass, pass0 + 1)
				h.eq("standing on the line records one take", run.tracks.size(), tracks0 + 1)
			"rush":
				# Two ticks, 1.5 m apart, both outside the band: only the swept
				# segment can see this crossing.
				run.player.teleport(room.to_global(Vector3(gate.x - 1.0, gate.y, gate.z)), 0.0)
				run._physics_process(1.0 / 60.0)
				run.player.teleport(room.to_global(Vector3(gate.x + 0.5, gate.y, gate.z)), 0.0)
				run._physics_process(1.0 / 60.0)
				h.eq("a tick that jumps the band advances one pass", run.room_pass, pass0 + 1)
				h.eq("a tick that jumps the band records one take", run.tracks.size(), tracks0 + 1)
			"teleport":
				# A jump is not a walk and must not invent a crossing on its own.
				run.player.teleport(room.to_global(Vector3(2.0, gate.y, gate.z)), 0.0)
				run._physics_process(1.0 / 60.0)
				run.player.teleport(room.to_global(Vector3(gate.x - 1.0, gate.y, gate.z)), 0.0)
				run._physics_process(1.0 / 60.0)
				h.eq("a jump short of the line spends nothing", run.room_pass, pass0)
				# Landing on the paint is still standing on it: one pass, no more.
				run.player.teleport(room.to_global(Vector3(gate.x, gate.y, gate.z)), 0.0)
				run._physics_process(1.0 / 60.0)
				run._physics_process(1.0 / 60.0)
				h.eq("landing on the line spends exactly one pass", run.room_pass, pass0 + 1)
				# Walking away behind the line must not spend another.
				run.player.teleport(room.to_global(Vector3(gate.x - 3.0, gate.y, gate.z)), 0.0)
				run._physics_process(1.0 / 60.0)
				h.eq("leaving the line after a landing spends nothing", run.room_pass, pass0 + 1)
		run.queue_free()
		await tree.process_frame
	Save.clear()
	Save.save_path = prev_save
