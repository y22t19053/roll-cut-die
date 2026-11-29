extends RefCounted

const Craft = preload("res://scripts/relay/craft.gd")


static func run(h, _tree = null) -> void:
	h.begin("craft")
	var empty := Craft.shoot(0, 0, 0)
	h.eq("nothing saved is the scrambled tier", empty.tier, "scrambled")
	h.eq("nothing saved earns nothing", empty.bonus, 0)
	h.eq("nothing left verdict (zh)", empty.zh, "什么都没剩下。")
	h.eq("nothing left verdict (en)", empty.en, "Nothing left over.")

	var clean := Craft.shoot(3, 2, 0)
	h.eq("marks and cuts pay their own rates", clean.bonus, 60)
	h.eq("five saved units earns clean", clean.tier, "clean")
	h.eq("clean verdict names both resources (zh)", clean.zh, "省下 3 枚标记、2 次喊卡：一条干净的成片。")
	h.eq("clean verdict names both resources (en)", clean.en, "3 marks and 2 cuts unspent: a clean answer print.")

	var steady := Craft.shoot(1, 0, 2)
	h.eq("one saved unit is steady", steady.tier, "steady")
	h.eq("steady verdict names the stock (zh)", steady.zh, "剩 1 枚标记：剪得稳。")
	h.eq("steady verdict uses singular (en)", steady.en, "1 mark left over: steady.")

	var rich := Craft.shoot(5, 5, 3)
	h.eq("a full kit is clean whatever the deaths", rich.tier, "clean")
	h.eq("bonus is capped at 100", rich.bonus, 100)
	h.eq("very large stock still earns the cap", Craft.shoot(9223372036854775807, 0, 3).bonus, 100)

	var negatives := Craft.shoot(-3, -2, 3)
	h.eq("negative stocks are treated as zero", negatives.bonus, 0)
	h.eq("negative marks do not cancel a cut", Craft.shoot(-3, 1, 3).bonus, 15)

	# The rule this file exists to guard: DIE is a verb, so death must never
	# change what the finished reel is worth.
	var no_death := Craft.shoot(3, 2, 0)
	var many_deaths := Craft.shoot(3, 2, 17)
	h.eq("deaths never change the bonus", many_deaths.bonus, no_death.bonus)
	h.eq("deaths never change the tier", many_deaths.tier, no_death.tier)
	h.eq("deaths never change the verdict", many_deaths.zh, no_death.zh)
	h.eq("deaths never change the English verdict", many_deaths.en, no_death.en)

	var line := Craft.score_line(3, 2, 0, true)
	var line_en := Craft.score_line(3, 2, 0, false)
	h.eq("same stocks produce the same line", Craft.score_line(3, 2, 9, true), line)
	h.ok("line includes the Chinese verdict", not clean.zh.is_empty() and line.contains(clean.zh))
	h.ok("line shows the bonus", line.contains("+60"))
	h.ok("Chinese line stays Chinese", not line.contains(clean.en) and line.contains("成片质量"))
	h.ok("English line stays English", line_en.contains(clean.en) and not line_en.contains("成片质量"))
	h.ok("both lines fit on one row", not line.contains("\n") and not line_en.contains("\n"))
