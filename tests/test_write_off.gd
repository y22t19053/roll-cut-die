extends RefCounted
## DIE is a verb. Writing a take off on purpose must cost exactly one death,
## never a CUT, and it must turn the set the same way a hit does.
##
## The design rule this guards: the player may choose to die to change the
## puzzle. If that ever silently costs a CUT, or fails to turn the stage, the
## verb stops being usable and the whole reading of the title collapses.

const Save = preload("res://scripts/relay/relay_save.gd")
const RELAY := "res://scenes/relay/run.tscn"

## The board runs on wall-clock timers, so this needs real frames.
const BOARD_FRAMES := 400
const READY_FRAMES := 240


static func run(h, tree = null) -> void:
	h.begin("write_off")
	if tree == null:
		h.ok("a tree is available for the scene test", false)
		return

	var packed = load(RELAY)
	h.ok("relay scene loads", packed != null)
	if packed == null:
		return

	var inst: Node = (packed as PackedScene).instantiate()
	tree.root.add_child(inst)
	await tree.process_frame
	await tree.process_frame
	h.ok("relay scene instantiates", is_instance_valid(inst))
	if not is_instance_valid(inst):
		return

	# Let the opening card and the first leg settle: DIE is a play-phase verb.
	for frame in READY_FRAMES:
		var slate = inst.get("slate")
		if int(inst.get("phase")) == 0 and (slate == null or not slate.is_running()):
			break
		await tree.process_frame

	inst.set("difficulty", 0)
	inst.set("deaths", 0)
	var cuts_before := int(inst.get("cut_stock"))
	var turned_before := int(inst.get_meta("turned", 0))

	h.ok("a write-off is accepted in play", bool(inst.call("_write_off")))
	h.eq("a write-off bills exactly one death", int(inst.get("deaths")), 1)
	h.ok("the card is up", bool(inst.get("_dying")))
	h.ok("a second write-off cannot stack", not bool(inst.call("_write_off")))
	h.eq("the guard keeps the ledger at one", int(inst.get("deaths")), 1)

	await _wait_for_card(inst, tree)
	h.ok("the card finishes", not bool(inst.get("_dying")))
	h.eq("a write-off never spends a CUT", int(inst.get("cut_stock")), cuts_before)
	h.ok("the set turns on a write-off", int(inst.get_meta("turned", 0)) > turned_before)

	var player = inst.get_node_or_null("Player")
	h.ok("the player node survives the write-off", player != null)
	if player != null:
		h.ok("the keyboard comes back", not bool(player.get("frozen")))
		h.ok("the player is back on the deck", player.global_position.y < 1.0)

	# The verb stays available: the second one is another rebuild, not a lockout.
	var before_second := int(inst.get("deaths"))
	h.ok("a second write-off is accepted after the card", bool(inst.call("_write_off")))
	h.eq("the second one bills again", int(inst.get("deaths")), before_second + 1)
	await _wait_for_card(inst, tree)

	Save.clear()
	inst.queue_free()
	await tree.process_frame
	await tree.process_frame


static func _wait_for_card(inst: Node, tree: SceneTree) -> void:
	for frame in BOARD_FRAMES:
		if not bool(inst.get("_dying")):
			return
		await tree.process_frame
