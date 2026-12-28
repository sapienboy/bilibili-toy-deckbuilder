extends RefCounted
## The rehearsal uses a normal live fight. It pins one real card in the
## opening hand by arranging the input deck before the deterministic shuffle.
const Shelf=preload("res://lab/sheets.gd")
const Fight=preload("res://scripts/fight.gd")

static func put_first(deck:Array,card:String,seed_id:int):
	if card.is_empty():return
	if card not in deck:
		var original=deck.find(card.trim_suffix("+"))
		if original>=0:deck[original]=card
		else:deck.append(card)
	var probe=Fight.new()
	probe.s={"seed":posmod(seed_id,2147483646)+1,"draw":range(deck.size())}
	probe._shuffle()
	var here=probe.s.draw.back()
	var prior=deck.find(card)
	deck[prior]=deck[here]
	deck[here]=card

static func stage(v,bench:Dictionary):
	v.start(bench.hero,bench.rank,bench.seed)
	var d=v.d
	d.chapter=Shelf.chapter(bench.enemy)
	d.map_id=6 if d.chapter==4 else Shelf.zone(bench.enemy)
	d.floor=2 if d.chapter==4 else 0
	d.wins=1
	if d.chapter==4:d.path=[0,0]
	d.relics=[] if bench.relic<0 else [bench.relic]
	put_first(d.deck,bench.card,bench.seed)
	v._battle(bench.enemy,bench.enemy in range(30,48))
	d.page.battle_seed=bench.seed
	d.page.erase("formation")
