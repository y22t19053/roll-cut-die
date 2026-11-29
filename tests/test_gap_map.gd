extends RefCounted
## GapMap names the openings the geometry builds, and the 180-degree rebuild is
## the move the whole puzzle language depends on. If a flip stops being an
## involution, or a door stops moving to the other half of the set, the space
## stops being legible.

const GapMap = preload("res://scripts/relay/gap_map.gd")


static func run(h, tree = null) -> void:
	h.begin("gap_map")
	var middle: Array = GapMap.gaps_for(1, "straight", 1, 3)
	h.eq("a middle set has two seams and a crew door", middle.size(), 3)
	h.eq("the left opening is a seam", middle[0]["kind"], GapMap.KIND_SEAM)
	h.eq("the right opening is a seam", middle[1]["kind"], GapMap.KIND_SEAM)
	h.eq("the crew door is one point two metres", middle[2]["width"], 1.2)
	h.near("the door sits at x 1.6", float(middle[2]["local"].x), 1.6, 0.001)
	h.near("the door sits in the -Z wall", float(middle[2]["local"].z), -3.0, 0.001)

	var first: Array = GapMap.gaps_for(0, "straight", -1, 3)
	h.eq("the first set opens onto the void on its left", first[0]["kind"], GapMap.KIND_EDGE)
	h.ok("the first set's left edge does not connect to another deck", not bool(first[0]["connects"]))
	var last: Array = GapMap.gaps_for(2, "straight", 1, 3)
	h.eq("the last set opens onto the void on its right", last[1]["kind"], GapMap.KIND_EDGE)

	var pocket_left: Array = GapMap.gaps_for(1, "l", -1, 3)
	h.eq("an L set with its pocket on -Z has no crew door", pocket_left.size(), 3)
	var pocket_kind := ""
	for gap: Dictionary in pocket_left:
		if gap["kind"] == GapMap.KIND_POCKET:
			pocket_kind = gap["kind"]
			h.near("the pocket is three metres wide", float(gap["width"]), 3.0, 0.001)
			h.near("the pocket opens on the -Z side", float(gap["local"].z), -3.70, 0.001)
	h.eq("the L set exposes a pocket", pocket_kind, GapMap.KIND_POCKET)

	var pocket_right: Array = GapMap.gaps_for(1, "l", 1, 3)
	h.eq("an L set with its pocket on +Z keeps the crew door", pocket_right.size(), 4)
	var sides := {}
	for gap: Dictionary in pocket_right:
		sides[gap["name"]] = gap
	h.ok("the crew door and the pocket sit on opposite walls",
		float(sides["DOOR"]["local"].z) < 0.0 and float(sides["POCKET"]["local"].z) > 0.0)

	# The rebuild: 180 degrees about the deck centre.
	var door: Dictionary = middle[2]
	var turned: Dictionary = GapMap.flip(door)
	h.near("a turned door moves to x 7.4", float(turned["local"].x), 7.4, 0.001)
	h.near("a turned door faces +Z", float(turned["local"].z), 3.0, 0.001)
	h.near("a turned door's normal reverses", float(turned["normal"].z), 1.0, 0.001)
	h.ok("the flip is marked on the gap", bool(turned["flipped"]))
	h.eq("the identity survives the flip", turned["id"], door["id"])
	h.eq("the room survives the flip", turned["room"], door["room"])
	h.eq("the width survives the flip", turned["width"], door["width"])

	var twice: Dictionary = GapMap.flip(turned, float(turned["length"]))
	h.near("two flips put the door back", float(twice["local"].x), float(door["local"].x), 0.001)
	h.near("two flips put the wall back", float(twice["local"].z), float(door["local"].z), 0.001)
	h.ok("two flips return the flag", not bool(twice["flipped"]))

	# World placement: the same local door in a set that has already turned.
	var room := Node3D.new()
	if tree == null:
		h.ok("a tree is available for the world transform test", false)
		return
	tree.root.add_child(room)
	room.position = Vector3(10.0, 0.0, 0.0)
	room.rotation.y = PI
	var w: Vector3 = GapMap.world(door, room)
	h.near("a turned set puts the door at world x 8.4", w.x, 8.4, 0.01)
	h.near("a turned set puts the door at world z 3.0", w.z, 3.0, 0.01)
	h.ok("the door's own centre passes the opening test", GapMap.contains(door, room, w))
	h.ok("a point two metres off the door does not",
		not GapMap.contains(door, room, w + Vector3(0.0, 0.0, 2.0)))
	room.queue_free()

	# Every gap carries the fields a puzzle needs; nothing is inferred later.
	var required := ["id", "room", "name", "kind", "local", "normal", "width", "connects", "allows_ghost"]
	var complete := true
	for gap: Dictionary in middle:
		for key: String in required:
			if not gap.has(key):
				complete = false
	h.ok("every gap carries the full record", complete)
	h.ok("ghosts may use every opening in this build",
		bool(middle[2]["allows_ghost"]))
