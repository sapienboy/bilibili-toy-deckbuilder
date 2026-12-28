extends "res://scripts/book.gd"
## The recorded 0.6 itineraries predate the new prints. Never used by a player save.
static var _prior:Dictionary={}

func _init():
	if _prior.is_empty():_prior=CardSet.build(false)
	_cards=_prior
	# Historical itinerary only. The 0.6 turns used these pre-trial effects.
	values={"flash":10,"guard":3,"ink":3,"guess":8,
		"flag":5,"hook":2,"needle":6,"umbrella":4,"seal":4,"sail":5,"shell":12,"tripod":7}
