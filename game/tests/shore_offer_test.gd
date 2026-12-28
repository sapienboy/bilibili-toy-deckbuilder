extends SceneTree
const Fixture=preload("res://tests/shore_fixture.gd")
const Voyage=preload("res://scripts/voyage.gd")
var tests=0
var errors=0
func check(ok:bool,label:String):
	tests+=1
	if not ok:
		errors+=1
		if errors<15:printerr("FAIL ",label)

func _init():
	for h in 4:
		for story in [-1,0,1,2,3]:
			var v=Fixture.offered(h,story)
			var label=str([h,story])
			check(v.d.page.event_id==(12+h if story<0 else 62+story*3),"wrong event "+label)
			var start=v.save_data()
			var offers=0
			for i in 3:
				var pack=v.event_offer(i)
				if pack.is_empty():continue
				offers+=1
				check(pack.size()==(3 if story<0 else 1) and v.d==start,"peek changed voyage "+label)
				var choice=Voyage.new()
				if not choice.load_data(JSON.parse_string(JSON.stringify(start))):
					check(false,"cannot reload "+label)
					continue
				check(choice.event_offer(i)==pack,"offer changes on save "+label)
				for item in pack:
					var book_entry=choice.book.card(item.id) if item.kind=="card" else choice.book.relic(item.id)
					check(item.name==book_entry.name and item.text==book_entry.text,"stale terms")
					if item.kind=="relic":check(choice.preview_relic(item.id),"cannot inspect offered relic")
				check(choice.act("voy_event",i),"cannot accept "+label)
				var first=pack[0]
				if story<0:
					for j in 3:check(choice.info().options[j].get(first.kind)==pack[j].id,"wrong drawing order "+label)
				elif first.kind=="card":check(choice.d.deck.back()==first.id,"wrong card "+label)
				else:check(choice.d.relics.back()==first.id,"wrong relic "+label)
				check(choice.event_offer(i).is_empty(),"stale offer "+label)
			check(offers==(1 if story<0 and h==3 else 2),"missing offer "+label)
			check(v.event_offer(3).is_empty() and not v.preview_relic(190),"forged or future choice "+label)
			if story<0:
				v.d.hp=1
				v.d.gold=0
				v._event_page(12+h)
				for i in 3:
					if v.d.page.options[i].enabled:continue
					var copy=v.save_data()
					check(v.event_offer(i).size()==3 and not v.act("voy_event",i) and copy==v.d,"disabled preview spends fee")
	var fresh=Fixture.setup(1,1,9)
	Fixture.enter(fresh)
	check(fresh.event_offer(0).is_empty(),"map leaks prize")
	fresh.act("voy_node",fresh.info().options.filter(func(o):return o.kind=="event").front().arg)
	check(fresh.event_offer(0).is_empty() and not fresh.preview_relic(186),"early choice leaks prize")
	print("Offers | ",tests," checks, ",errors," failures")
	quit(int(errors>0))
