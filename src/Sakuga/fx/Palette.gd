extends Reference

# Three values per hue, brightest where the eye should go: core, main, deep.

const PAPER := Color("fff8ec")
const INK := Color("0b0c10")

const STEEL := {"core": Color("f4fbff"), "main": Color("8fc7ea"), "deep": Color("2c4f8f")}
const BLOOD := {"core": Color("ffe9e2"), "main": Color("ee2240"), "deep": Color("6d0b2b")}
const POWDER := {"core": Color("fff6cf"), "main": Color("ffa524"), "deep": Color("a3300f")}
const GOLD := {"core": Color("fffbe0"), "main": Color("ffd23f"), "deep": Color("a55a10")}
const DUST := {"core": Color("8c93a8"), "main": Color("565d74"), "deep": Color("2b3042")}

# What each fighter's blows look like. Whoever is not listed hits in gold.
const FIGHTERS := {
	"SwordGuy": {"blade": STEEL, "hit": BLOOD, "shot": POWDER, "trail": BLOOD},
}
const ANYONE := {"blade": GOLD, "hit": GOLD, "shot": GOLD, "trail": STEEL}


static func of(fighter) -> Dictionary:
	return FIGHTERS.get(fighter.filename.get_file().get_basename(), ANYONE)
