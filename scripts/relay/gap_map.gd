extends RefCounted
## GapMap — names the openings the set geometry already builds.
##
## The deck is a 9 x 6 box with a wall at z = +-2.94. Three kinds of opening
## exist in the built world and this file is the only place that says so in
## coordinates a puzzle can reason about:
##
##   seam    the open end where one deck meets the next (x = 0 or x = LENGTH)
##   edge    the same opening at the first / last set, where it faces the void
##   door    the 1.2 m crew door in the -Z wall at x = 1.6
##   pocket  the 3.0 m side pocket an L-shaped set opens in one wall
##
## Topology is data, not scene structure. `flip()` is the 180-degree rebuild the
## death pipeline performs, expressed as the same transform for every gap, so a
## puzzle can ask "where is that door after the set turns?" without reading a
## single MeshInstance3D.

const KIND_SEAM := "seam"
const KIND_EDGE := "edge"
const KIND_DOOR := "door"
const KIND_POCKET := "pocket"

const DECK_LENGTH := 9.0
const DECK_HALF_Z := 3.0
const DOOR_X := 1.6
const DOOR_WIDTH := 1.2
const POCKET_HALF_WIDTH := 1.5
const POCKET_Z := 3.70
const SEAM_WIDTH := 6.0


## Every gap a room exposes. `hand` is the room's +1/-1 side choice; an L room
## opens its pocket on that side, which also means the -Z crew door is only
## present when the pocket is not there.
static func gaps_for(room_index: int, kind: String, hand: int, bays: int, length := DECK_LENGTH) -> Array:
	var out: Array = []
	var left_connects := room_index > 0
	var right_connects := room_index < bays - 1
	out.append(_gap(room_index, "L", KIND_SEAM if left_connects else KIND_EDGE,
		Vector3(0.0, 0.05, 0.0), Vector3(-1.0, 0.0, 0.0), SEAM_WIDTH, left_connects, length))
	out.append(_gap(room_index, "R", KIND_SEAM if right_connects else KIND_EDGE,
		Vector3(length, 0.05, 0.0), Vector3(1.0, 0.0, 0.0), SEAM_WIDTH, right_connects, length))
	var pocket_side := hand if kind == "l" else 0
	if pocket_side != -1:
		out.append(_gap(room_index, "DOOR", KIND_DOOR,
			Vector3(DOOR_X, 0.05, -DECK_HALF_Z), Vector3(0.0, 0.0, -1.0), DOOR_WIDTH, true, length))
	if pocket_side != 0:
		out.append(_gap(room_index, "POCKET", KIND_POCKET,
			Vector3(length * 0.5, 0.05, POCKET_Z * pocket_side),
			Vector3(0.0, 0.0, pocket_side), POCKET_HALF_WIDTH * 2.0, true, length))
	return out


## The 180-degree rebuild, in local coordinates: x -> length - x, z -> -z,
## normals reverse. Called twice it is the identity, which is what makes a turn
## a puzzle move rather than a random reshuffle.
static func flip(gap: Dictionary, length := DECK_LENGTH) -> Dictionary:
	var local: Vector3 = gap["local"]
	var normal: Vector3 = gap["normal"]
	return {
		"id": String(gap["id"]),
		"room": int(gap["room"]),
		"name": String(gap["name"]),
		"kind": String(gap["kind"]),
		"local": Vector3(length - local.x, local.y, -local.z),
		"normal": Vector3(-normal.x, normal.y, -normal.z),
		"width": float(gap["width"]),
		"connects": bool(gap["connects"]),
		"allows_ghost": bool(gap["allows_ghost"]),
		"flipped": not bool(gap.get("flipped", false)),
		"length": float(gap.get("length", length)),
	}


## World position of a gap, given the room's own transform. The deck turns with
## the room, so this is the only conversion a caller needs.
static func world(gap: Dictionary, room: Node3D) -> Vector3:
	return room.to_global(gap["local"])


## True when a world point sits inside the opening, allowing a body of `radius`
## to pass. Used by tests and by the outside/inside state, never by collision.
static func contains(gap: Dictionary, room: Node3D, world_pos: Vector3, radius := 0.32) -> bool:
	var p: Vector3 = room.to_local(world_pos)
	var local: Vector3 = gap["local"]
	var normal: Vector3 = gap["normal"]
	var along := Vector3(-normal.z, 0.0, normal.x)
	var across: float = absf((p - local).dot(along))
	var depth: float = absf((p - local).dot(normal))
	return across <= float(gap["width"]) * 0.5 + radius and depth <= 0.75 + radius


static func _gap(room_index: int, name: String, kind: String, local: Vector3, normal: Vector3,
		width: float, connects: bool, length: float) -> Dictionary:
	return {
		"id": "r%d_%s" % [room_index, name.to_lower()],
		"room": room_index,
		"name": name,
		"kind": kind,
		"local": local,
		"normal": normal,
		"width": width,
		"connects": connects,
		# Ghosts walk recorded world paths, so every opening is open to them.
		"allows_ghost": true,
		"flipped": false,
		"length": length,
	}
