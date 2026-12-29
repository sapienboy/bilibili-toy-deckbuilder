extends SceneTree
## Generate the sample via the exact same importer and serializer as the UI.
const Model=preload("res://lab/sheets.gd")
const Practice=preload("res://lab/practice.gd")
func _init():
	var desk=Model.new()
	desk.open(false)
	var source=desk.document()
	source.values={"card/0_00/fx0_a":19,"card/0_00/cost":2,"card/0_00+/cost":0,"relic/2/0":11,
		"enemy/0/hp":150,"enemy/0/0_0_power":18,"hero/0/hp":99,"hero/0/energy":5,"hero/0/draw":7}
	source.bench.relic=2
	var file=OS.get_cmdline_user_args()[0]
	if not desk.load_text(JSON.stringify(source)) or not desk.store_file(file):
		quit(1)
		return
	var other=Model.new()
	other.open(false)
	if not other.load_text(FileAccess.get_file_as_string(file)) or other.document()!=source:
		quit(2)
		return
	var v=preload("res://scripts/voyage.gd").new()
	Practice.stage(v,other.game)
	var f=preload("res://scripts/fight.gd").new()
	f.start(v.d,0,false,other.game.seed)
	if f.s.foe_hp!=150 or f.s.hp!=99 or f.s.hand[0]!="0_00" or not f.play(0) or f.s.foe_hp!=131 or f.s.energy!=3:
		quit(3)
		return
	# 同一份方案重开，先潮后刃才能触发朱砂印。
	for amount in [11,1]:
		if not other.set_value("relic/2/0",amount) and amount!=11:
			quit(4)
			return
		Practice.stage(v,other.game)
		f=preload("res://scripts/fight.gd").new()
		f.start(v.d,0,false,other.game.seed)
		var slot=f.s.hand.find("0_01")
		if slot<0 or not f.play(slot) or f.s.foe_hp!=150 or not f.play(0):
			quit(5)
			return
		if f.s.foe_hp!=131-amount or f.s.energy!=2:
			quit(6)
			return
		print("First tide at ",slot+1," then blade, remaining HP ",f.s.foe_hp)
	print("Verified portable trial sheet")
	quit()
