extends SceneTree
## A printed deck for each timing. Use the unmodified engine for shuffle,
## play, targeting, arts, enemy action, victory and save round trips.
## No chosen start, reward or health here enters the voyage panel.
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Rel=preload("res://scripts/reliquary.gd")
const Fight=preload("res://scripts/fight.gd")
const Formation=preload("res://scripts/formation.gd")
var original=Fight.new()
var with_gift=Fight.new()
var restored=Fight.new()
var checks=0
var errors=0
var shuffle=[]
var covered={}

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<=36:printerr("FAIL ",why)

func data(h:int,deck:Array,gifts:Array)->Dictionary:
	return {"hero":h,"difficulty":1,"chapter":1,"wins":1,"rules":7,"map_id":0,
		"hp":54,"max_hp":original.book.hero(h).hp,"deck":deck,"relics":gifts}

func catalog():
	check(Gifts.KEEPERS==Rel.KEEPERS and Gifts.KEEPERS.size()==18,"owner order")
	check(Gifts.pool(404).is_empty() and Gifts.owner(77)==-1 and Gifts.owner(186)==-1,"range")
	for value in [null,77,186,-1,"78",78.5,true]:
		check(not Gifts.valid(value),"invalid ID "+str(value))
	var names={}
	for id in Gifts.BASE:names[original.book.relic(id).name]=true
	var texts={}
	var lore={}
	for i in Gifts.KEEPERS.size():
		var boss=Gifts.KEEPERS[i]
		var pool=Gifts.pool(boss)
		check(pool.size()==4,"reward count for "+str(boss))
		for slot in pool.size():
			var id=pool[slot]
			check(id==78+6*i+slot and Gifts.valid(id) and Gifts.owner(id)==boss,"owner mismatch "+str(id))
			var item=Gifts.item(id)
			var actual=original.book.relic(id)
			check(not item.name.is_empty() and not names.has(item.name),"duplicate name "+item.name)
			check(not item.text.is_empty() and not texts.has(item.text),"duplicate effect "+item.name)
			check(not item.lore.is_empty() and not lore.has(item.lore),"duplicate object story "+item.name)
			check(actual.name==item.name and actual.text==item.text and Rel.fragment(id)==item.lore,"catalog mismatch "+item.name)
			check(Gifts.rank(id)==5 and actual.rarity=="镇海" and actual.rank==Gifts.rank(id),"rarity "+item.name)
			names[item.name]=true
			texts[item.text]=true
			lore[item.lore]=true

func crew():
	# Independent starters, a real squad and no fixed draw order. This pass
	# checks the common interface for all four couriers, not victory rates.
	for h in 4:
		for id in Gifts.ITEMS:
			var d=data(h,original.book.starter(h),[id])
			d.formation=Formation.lineup(0,0,false)
			with_gift.start(d,0,false,id+791)
			check(not with_gift.s.sides.is_empty(),"missing squad")
			for n in 3:
				if not with_gift.s.outcome.is_empty():break
				var slot=-1
				for i in with_gift.s.hand.size():
					if original.book.card(with_gift.s.hand[i]).cost<=with_gift.s.energy:
						slot=i
						break
				if slot<0:break
				check(with_gift.play(slot),"starter rejected "+str([h,id]))
			if with_gift.s.outcome.is_empty():check(with_gift.end_turn(),"starter turn "+str([h,id]))
			check(with_gift.s.hand.size()<=10 and with_gift.s.energy>=0,"limits "+str([h,id]))

			var saved=with_gift.save_data()
			check(restored.load_data(JSON.parse_string(JSON.stringify(saved))) and restored.save_data()==saved,"restore "+str([h,id]))

func _init():
	catalog()
	crew()
	for id in range(Gifts.BASE,Gifts.LIMIT):
		if not Gifts.valid(id):
			check(id not in Rel.catalogue() and Gifts.valid(Gifts.restore_id(id)),"retired "+str(id))
			check(Gifts.owner(Gifts.restore_id(id))==Gifts.KEEPERS[(id-Gifts.BASE)/6],"owner migration")
	print("Keeper gifts ",Gifts.ITEMS.size()," items, ",checks," checks, ",errors," failures")
	quit(int(errors>0))
