class_name GagMeets
extends RefCounted
## The town's running gags know each other (THE-308): the well is waiting in for the snail, the goose has been having somebody else's
## bath. Whoever Pip talks to asks `take` first; when he knows both halves of one they say that, once, in place of their usual. It
## costs none of their own story: nothing they count is counted. Words: lines/gags_meet.txt. Flag: the conversation's own name.

const FILE := "res://lines/gags_meet.txt"
const WHO := {
	"well": ["meet_well_parcel", "meet_well_delivered"],
	"snail": ["meet_snail_well", "meet_snail_goslings"],
	"statue": ["meet_statue_knees", "meet_statue_dance"],
	"goose": ["meet_goose_bath"],
	"bin": ["meet_bin_goslings"],
}


static func _count(flag: String) -> int:
	return int(GameState.get_flag(flag, 0))


static func ready(conv: String) -> bool:
	match conv:
		"meet_well_parcel":
			return _count("parcel_talks") >= 1 and _count("well_talks") >= 2
		"meet_snail_well":
			return heard("meet_well_parcel")
		"meet_well_delivered":
			return heard("meet_snail_well")
		"meet_snail_goslings":
			return Goslings.state() > 0 and _count("parcel_talks") >= 1
		"meet_statue_knees":
			return ShyStatue.met() and _count("well_talks") >= 3
		"meet_statue_dance":
			return ShyStatue.met() and _count(ClockStrikes.COUNT) >= 1
		"meet_goose_bath":
			return BinDweller.visits() >= 5 and GameState.get_flag("goslings_mother_met") == true
		"meet_bin_goslings":
			return Goslings.state() > 0 and _count("bin_home_sits") >= 1
	return false


static func heard(conv: String) -> bool:
	return GameState.get_flag(conv) == true


## What `who` has to say about one of the others, or "". It counts as said.
static func take(who: String) -> String:
	for conv: String in WHO[who]:
		if not heard(conv) and ready(conv):
			GameState.set_flag(conv, true)
			return conv
	return ""


## The lines file a conversation is in: this one's, or the one they always use.
static func file_of(conv: String, usual: String) -> String:
	return FILE if conv.begins_with("meet_") else usual
