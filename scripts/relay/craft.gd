extends RefCounted


## What a run's leftovers are worth on the answer print.
##
## Deaths are deliberately not read here. Dying is a verb in this game, so a
## take written off on purpose must not make the finished reel worth less; the
## only thing this line prices is how much of the kit the player did not have to
## burn. The parameter stays in the signature so callers do not have to care.
static func shoot(marks_left: int, cuts_left: int, _deaths: int) -> Dictionary:
	var marks := maxi(marks_left, 0)
	var cuts := maxi(cuts_left, 0)
	# Cap each contribution before multiplying so even large stocks cannot overflow.
	var bonus := mini(bonus_cap(marks, cuts), 100)
	var units := mini(marks, 10) + mini(cuts, 7)

	var zh_stock := PackedStringArray()
	var en_stock := PackedStringArray()
	if marks > 0:
		zh_stock.append("%d 枚标记" % marks)
		en_stock.append("%d %s" % [marks, "mark" if marks == 1 else "marks"])
	if cuts > 0:
		zh_stock.append("%d 次喊卡" % cuts)
		en_stock.append("%d %s" % [cuts, "cut" if cuts == 1 else "cuts"])
	var zh_left := "、".join(zh_stock)
	var en_left := " and ".join(en_stock)
	var zh := "什么都没剩下。"
	var en := "Nothing left over."
	var tier := "scrambled"
	if units == 0:
		pass
	elif units <= 4:
		tier = "steady"
		zh = "剪得稳。"
		en = "Steady."
		if not zh_stock.is_empty():
			zh = "剩 %s：剪得稳。" % zh_left
			en = "%s left over: steady." % en_left
	else:
		tier = "clean"
		zh = "一条干净的成片。"
		en = "A clean answer print."
		if not zh_stock.is_empty():
			zh = "省下 %s：一条干净的成片。" % zh_left
			en = "%s unspent: a clean answer print." % en_left
	return {"bonus": bonus, "tier": tier, "zh": zh, "en": en}


## The uncapped stock value. Kept separate so the cap is one number to change.
static func bonus_cap(marks: int, cuts: int) -> int:
	return mini(marks, 10) * 10 + mini(cuts, 7) * 15


## One language, like every other line on the call sheet: the sheet is read, not
## deciphered, and printing both at once made the widest line the hardest one.
static func score_line(marks_left: int, cuts_left: int, deaths: int, zh: bool) -> String:
	var print_info := shoot(marks_left, cuts_left, deaths)
	if zh:
		return "成片质量 +%d　%s" % [print_info.bonus, print_info.zh]
	return "CRAFT +%d  %s" % [print_info.bonus, print_info.en]
