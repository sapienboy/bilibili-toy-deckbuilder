extends "res://scripts/voyage.gd"
## Retain only enough of the old chart to reproduce the 0.6 reference journeys.
func _init():
	book=preload("res://tests/archived_book.gd").new()

func _start_chart(hero:int, difficulty:int, seed_value:int, archived:bool=false, rules:int=6):
	super._start_chart(hero,difficulty,seed_value,archived,rules)
	d.tide=0
	d.bursts=0

func load_data(data:Dictionary)->bool:
	if not super.load_data(data):return false
	d.tide=int(data.get("tide",0))
	d.bursts=int(data.get("bursts",0))
	return true

# Preserve health budgets of the historical eight-stop charts only.
func _win_recovery():
	pass

func _crossing():
	var amount=[34,22,20,19,17,15][d.difficulty]
	d.hp=mini(d.max_hp,d.hp+ceili(d.max_hp*amount/100.))

func finish_battle(result:Dictionary)->bool:
	if not super.finish_battle(result):return false
	d.tide=result.get("tide",d.tide)
	d.bursts+=int(result.get("tide_bursts",0))
	return true
