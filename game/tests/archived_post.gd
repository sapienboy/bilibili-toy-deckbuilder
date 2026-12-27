extends "res://scripts/main.gd"
## Isolate old reference journeys. New saves, slots and play sessions use main.gd.
func _init():
	book=preload("res://tests/archived_book.gd").new()
func make_voyage():
	return preload("res://tests/archived_voyage.gd").new()
func make_fight():
	return preload("res://tests/archived_fight.gd").new()
