extends SceneTree
## Cross-cutting project contracts. The authored route and interaction suites
## exercise behavior. Here we prevent catalogue, presentation and save drift.
const Rules=preload("res://scripts/foundation.gd")
const Book=preload("res://scripts/book.gd")
const Boss=preload("res://scripts/boss_plates.gd")
const Atlas=preload("res://scripts/tide_archive.gd")
const Registry=preload("res://scripts/registry.gd")
const Score=preload("res://scripts/score.gd")
const Music=preload("res://scripts/soundstage.gd")
const Islands=preload("res://scripts/shore_events.gd")
const Listening=preload("res://scripts/listening_room.gd")
const Meter=preload("res://scripts/tide_meter.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Reply=preload("res://scripts/reply.gd")
const Board=preload("res://scripts/battle_view.gd")
var book=Book.new()
var errors=0
var checks=0

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<32:printerr("FAIL ",why)

func art(stem:String):
	var url="res://assets/art/"+stem+".webp"
	check(ResourceLoader.exists(url),"missing plate "+url)

func _init():
	_check_energy_dial()
	art("lampfish")
	check(ProjectSettings.get_setting("application/config/icon")=="res://icon.png","launcher icon")
	check(ResourceLoader.exists("res://assets/whale_seal.png"),"wax seal for saves")
	var folio=preload("res://scripts/archive.gd")
	check(folio.MANUAL.size()==folio.NOTE_TOPICS.size() and folio.MANUAL.size()==folio.NOTE_PICTURES.size(),"manual captions and navigation")
	check(folio.TABS[1]=="信物","keepsake label")
	for leaf in folio.MANUAL:
		check(leaf.size()==3 and not str(leaf[1]).is_empty() and not str(leaf[1]).contains("遗物"),"missing or outdated manual text")
	for file in Rules.ART_REFERENCE:art(file)
	check(Rules.CHAPTERS==3 and Voyage.STATIONS==8 and Atlas.CHAPTERS.size()==3,"voyage length")
	check(Book.HAND_LIMIT==10 and Meter.MAXIMUM==3 and Reply.PRICE==2,"combat constraints")
	check(Atlas.STAMPS==["归岸","放海","守灯"] and Atlas.EPILOGUES.size()==8,"story seals")
	check(Islands.ENTRIES.size()>=60,"event breadth")
	check(Rules.HEROES.size()==4 and Rules.MATERIALS.size()==4 and Rules.ACCENTS.size()==4,"art direction")
	check(Rules.RARITIES==["初始","普通","稀有","史诗","传说"],"rank list")
	var powers=0
	for hero in Rules.HEROES.size():
		check(book.hero(hero).name==Rules.HEROES[hero],"hero identity "+str(hero))
		var catalogue=book.collection_ids(hero)
		var default_pool=book.reward_ids(hero)
		check(catalogue.size()==Rules.COLLECTION_SIZE and catalogue.size()>=50,"collection size")
		check(default_pool.size()==Rules.STARTING_POOL,"default pool")
		check(book.starter(hero).size()==10,"initial deck")
		var counts=[0,0,0,0,0]
		var passive=0
		var replies=0
		for i in catalogue.size():
			var id=catalogue[i]
			var c=book.card(id)
			var up=book.card(id+"+")
			check(c.art==i and c.hero==hero and c.art==up.art,"stable art "+id)
			check(Registry.card_open({},hero,i)==(id in default_pool),"open/reward parity "+id)
			check(c.suit in range(3) and c.rank in range(5) and c.rank==up.rank,"color or frame "+id)
			check(c.kind==up.kind and c.kind in ["card","power"],"power identity "+id)
			counts[c.rank]+=1
			passive+=int(c.kind=="power")
			replies+=int(Reply.marked(c))
			art(Rules.page(hero,i))
		check(counts==[4,23,23,17,5],"rarity distribution")
		check(passive==[13,15,12,12][hero] and replies==1,"hero powers and replies")
		powers+=passive
	check(powers==52,"power total")
	var relics={}
	for n in Rules.RELICS:
		var item=book.relic(n)
		check(not relics.has(item.name) and not item.text.is_empty(),"duplicate/missing relic "+item.name)
		relics[item.name]=true
	var sound=Score.new()
	var intros=[]
	var pairs=[]
	var foes=[]
	var keepers=[]
	for region in range(6):
		for stem in ["sea","boss"]:art(stem+str(region))
		if region==5:
			for plate in Boss.DRAGON_KEYS:art(plate)
		else:art("head"+str(region))
		var bosses=book.boss_pool(region)
		keepers.append_array(bosses)
		var guards=book.elite_pool(region)
		var patrol=book.foe_pool(region)
		check(bosses.size()==3 and guards.size()==3 and patrol.size()==4,"regional enemy variety")
		for i in bosses+guards+patrol:
			check(i not in foes and i in book.enemy_ids(),"regional identity "+str(i))
			foes.append(i)
		for id in bosses:
			check(Boss.sea(id)==region,"wrong plate index")
			if id==14:check(Boss.slot(id,1)==-1,"preserve the first clock's original portrait")
			else:check(Boss.available(id,1),"missing primary portrait "+str(id))
			check(Boss.available(id,2),"missing second portrait "+str(id))
			if region==5:check(Boss.single(id,1) and Boss.single(id,2),"missing independent dragon "+str(id))
			var pair=Music.pair(id)
			check(pair.size()==2 and pair[0]!=pair[1] and pair not in pairs,"repeated arrangement")
			pairs.append(pair)
			for cue in pair:check(ResourceLoader.exists("res://assets/audio/"+cue+".ogg"),"missing battle music "+cue)
			var voice=sound.call_sign(id)
			check(voice!="" and voice not in intros,"missing or shared herald "+str(id))
			intros.append(voice)
			check(Listening.NOTES.has(id) and Music.title(id)!="","missing listening entry")
	check(keepers==Rules.KEEPER_ORDER,"keeper sequence")
	check(foes.size()==60 and book.enemy_ids().size()==60,"full roster")
	print("Foundation: ",checks," checks, ",errors," failures.")
	quit(int(errors>0))

func _check_energy_dial():
	check(Rules.BASE_ENERGY==3,"default opening energy")
	for capacity in 25:
		for value in capacity+1:
			for cost in [0,1,2,3,4]:
				var arcs=Board.energy_segments(value,capacity,cost)
				check(arcs.size()==capacity,"one slot per energy point")
				var paid=cost if cost<=value else 0
				var end=-PI*.5
				for i in arcs.size():
					var arc=arcs[i]
					check(arc.start>end and arc.start<arc.end and arc.end<PI*1.5,"separated, clockwise arcs")
					check(arc.lit==(i<value) and arc.preview==(i<value and i>=value-paid),"preview cannot spend")
					end=arc.end
	check(Board.energy_segments(5,3).size()==5,"refund can exceed opening energy")
	var overflow=Board.energy_segments(500000000,1000000000,2)
	check(overflow.size()==3 and overflow[1].preview and not overflow[2].lit,"large values allocate only three bands")
