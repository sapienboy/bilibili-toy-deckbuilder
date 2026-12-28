extends SceneTree
## Fixed extreme values, not game balance samples. Drive the real first
## hand, enemy reply and JSON serialization at both ends of the editor.
const Model=preload("res://lab/sheets.gd")
const Practice=preload("res://lab/practice.gd")
const Tune=preload("res://scripts/tuning.gd")
const Fight=preload("res://scripts/fight.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Score=preload("res://scripts/score.gd")
var model=Model.new()
var errors=0
var checks=0
var test=""
var encounters=0

func check(ok:bool,msg:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<=18:printerr("FAIL ",test," ",msg)

func begin(bench:Dictionary):
	var v=Voyage.new()
	Practice.stage(v,bench)
	var f=Fight.new()
	f.start(v.d,bench.enemy,v.d.page.elite,bench.seed)
	encounters+=1
	return f

func restore(f):
	var later=Fight.new()
	var data=f.save_data()
	check(later.load_data(JSON.parse_string(JSON.stringify(data))) and later.s==data,"JSON mismatch")

func numbers(side:String):
	var doc=model.document()
	doc.values={}
	doc.bench=Model.DEFAULT_GAME.duplicate()
	for k in Tune.fields:
		var field=Tune.fields[k]
		doc.values[k]=field[side]
		if field.group.begins_with("hero/") and k.get_file() in ["hp","energy"]:doc.values[k]=field.hi
		if field.group.begins_with("enemy/") and k.ends_with("/hp"):doc.values[k]=field.hi
	check(model.load_text(JSON.stringify(doc)),model.last_error)
	for h in 4:
		for i in 76:
			for plus in ["","+"]:
				test=side+" card %d_%02d"%[h,i]+plus
				var b=Model.DEFAULT_GAME.duplicate()
				b.hero=h
				b.card="%d_%02d"%[h,i]+plus
				var f=begin(b)
				var w=f.view()
				check(w.hand[0]==b.card and w.hand.size()<=10,"first")
				check(f.play(0),"refused legal card")
				restore(f)
				if f.s.outcome=="":
					check(f.end_turn(),"end")
					check(f.s.hand.size()<=10,"draw cap")
					restore(f)
	for id in model.book.enemy_ids()+[112]:
		test=side+" enemy "+str(id)
		var b=Model.DEFAULT_GAME.duplicate()
		b.enemy=id
		b.rank=5
		var f=begin(b)
		var w=f.view()
		restore(f)
		check(w.hits in range(5) and w.per_hit>=0,"hits "+str(w.hits))
		for step in 3:
			if f.s.outcome!="":break
			var before=f.view()
			check(f.end_turn(),"end")
			var after=f.view()
			restore(f)
			check(before.hits<=4 and after.hits<=4,"contact width")
	for id in preload("res://scripts/reliquary.gd").catalogue():
		test=side+" relic "+str(id)
		var b=Model.DEFAULT_GAME.duplicate()
		b.relic=id
		b.hero=maxi(model.index["relic/%d"%id].hero,0)
		b.card=str(b.hero)+"_00"
		var f=begin(b)
		restore(f)
		if f.s.outcome=="":check(f.play(0),"first card")
		if f.s.outcome=="":check(f.end_turn(),"end")
		restore(f)

func _init():
	model.open(false)
	numbers("hi")
	numbers("lo")
	print("Limit checks ",checks," across ",encounters," encounters, ",errors," errors")
	quit(1 if errors>0 else 0)
