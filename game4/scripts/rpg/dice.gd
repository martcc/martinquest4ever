class_name Dice
## D&D dice. Expressions look like "1d12", "2d6+3", "1d4-1" or a plain number.
##   Dice.d20()                      -> {"rolls": [14], "kept": 14}
##   Dice.d20(Dice.ADVANTAGE)        -> {"rolls": [9, 17], "kept": 17}
##   Dice.roll("1d6+2")              -> {"rolls": [4], "bonus": 2, "total": 6}

const NORMAL := 0
const ADVANTAGE := 1
const DISADVANTAGE := -1


static func die(sides: int) -> int:
	return randi_range(1, sides)


## A d20 roll, keeping the higher (advantage) or lower (disadvantage) of two.
static func d20(mode := NORMAL) -> Dictionary:
	var a := die(20)
	if mode == NORMAL:
		return {"rolls": [a], "kept": a}
	var b := die(20)
	return {"rolls": [a, b], "kept": maxi(a, b) if mode == ADVANTAGE else mini(a, b)}


## Rolls an expression. crit doubles the number of dice (not the bonus), like a critical hit.
static func roll(expr: String, crit := false) -> Dictionary:
	var e := expr.replace(" ", "").to_lower()
	var bonus := 0
	var dice_part := e
	for sign_char in ["+", "-"]:
		var i := e.rfind(sign_char)
		if i > 0:
			dice_part = e.substr(0, i)
			bonus = int(e.substr(i))
			break
	var rolls: Array[int] = []
	if dice_part.contains("d"):
		var count := maxi(1, int(dice_part.get_slice("d", 0)))
		var sides := int(dice_part.get_slice("d", 1))
		if crit:
			count *= 2
		for i in count:
			rolls.append(die(sides))
	else:
		bonus += int(dice_part)
	var total := bonus
	for r in rolls:
		total += r
	return {"rolls": rolls, "bonus": bonus, "total": maxi(1, total), "expr": expr}


## "+3", "-1", "+0"
static func mod_text(m: int) -> String:
	return ("+%d" % m) if m >= 0 else str(m)
