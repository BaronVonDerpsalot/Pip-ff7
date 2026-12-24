class_name ScoreWords
extends RefCounted
## Puts a minigame's score into its host's words (lines/minigame_after.txt), spelled out as the rest of the talk is:
## {score} is "twelve", {score:reed} is "twelve reeds", "one reed" or "no reeds", {score:foot|feet} for an odd plural.
## {Score...} starts with a capital.

const ONES: Array[String] = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven",
	"twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
const TENS: Array[String] = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]


static func fill(text: String, n: int) -> String:
	if not text.containsn("{score"):
		return text
	var out := text
	for m in RegEx.create_from_string("\\{([Ss])core(?::([^}|]+)(?:\\|([^}]+))?)?\\}").search_all(text):
		var said := "nought" if n == 0 and m.get_string(2) == "" else number(n)
		if m.get_string(2) != "":
			var many := m.get_string(3) if m.get_string(3) != "" else m.get_string(2) + "s"
			said += " " + (m.get_string(2) if n == 1 else many)
		if m.get_string(1) == "S":
			said = said.left(1).to_upper() + said.substr(1)
		out = out.replace(m.get_string(), said)
	return out


## 0 to 999 in words, digits after that.
static func number(n: int) -> String:
	if n < 0 or n > 999:
		return str(n)
	if n < 20:
		return ONES[n]
	if n < 100:
		return TENS[n / 10] + ("-" + ONES[n % 10] if n % 10 > 0 else "")
	var hundreds := ("a" if n < 200 else ONES[n / 100]) + " hundred"
	return hundreds + (" and " + number(n % 100) if n % 100 > 0 else "")
