extends SceneTree
## Previously dual-purpose starter cards always resolve their printed face.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
var book=Book.new()
var checks=0
var failed=0
var section=""

func verify(condition:bool,why:String):
	checks+=1
	if not condition:
		failed+=1
		if failed<15:push_error(section+" "+why)

func opening(h:int,version:String,hp:int):
	var card="%d_02"%h+version
	var deck=[]
	for i in 10:deck.append(card)
	var f=Fight.new()
	f.start({"hero":h,"max_hp":book.hero(h).hp,"hp":hp,"wins":1,"difficulty":1,
		"chapter":1,"relics":[],"deck":deck},11,false,9207)
	return f

func bookmark(v,label:String):
	var current=v.save_data()
	var old=current.duplicate(true)
	var shown=[old.page]
	if old.stage=="deckpick":shown.append(old.previous.page)
	var replaced=0
	for page in shown:
		for option in page.options:
			if option.has("card") or option.has("relic") or option.action=="voy_talent":
				option.desc="旧书签中的说明"
				replaced+=1
	var reopened=preload("res://scripts/voyage.gd").new()
	verify(replaced>0 and reopened.load_data(JSON.parse_string(JSON.stringify(old))),"reopen "+label)
	# The entire voyage, including RNG, offer order, price and sold labels,
	# must match a freshly printed page after a JSON round trip.
	verify(reopened.save_data()==current,"old wording or other changes "+label)

func old_bookmarks():
	section="saved pages"
	for h in 4:
		var v=preload("res://scripts/voyage.gd").new()
		v.start(h,1,3181)
		var region=v.info().options[0]
		v.act(region.action,region.arg)
		if v.d.rows.is_empty():
			var step=v.info().options[0]
			v.act(step.action,step.arg)
		v._relic_page("chest")
		bookmark(v,"three gifts")
		v.d.letters.append(v.Tide.STAMPS[0])
		v._talent_page()
		bookmark(v,"talent")
		v.d.letters.pop_back()
		v._card_page(0)
		bookmark(v,"three cards")
		v.d.gold=150
		v._make_shop()
		bookmark(v,"shop")
		v.d.stock[1].sold=true
		v._shop_page()
		bookmark(v,"sold")
		v._buy(2)
		bookmark(v,"shop behind deck")
		v._camp()
		v._deck_page("upgrade","camp")
		bookmark(v,"upgrade")

func _initialize():
	old_bookmarks()
	for h in 4:
		for version in ["","+"]:
			for hp in [1,2,3,40]:
				section="%d_02"%h+version
				var f=opening(h,version,hp)
				var count=f.s.hand.size()
				var old=f.save_data()
				old.reply_used=true
				old.tide=2
				old.tide_bursts=1
				old.erase("returning")
				old.erase("rules")
				var clone=Fight.new()
				verify(clone.load_data(JSON.parse_string(JSON.stringify(old))),"old save")
				verify(clone.s==f.s and not clone.s.has("reply_used") and not clone.s.has("tide") and not clone.s.has("tide_bursts"),"retired flag stripped")
				verify(not clone.has_method("reply_info"),"no alternate action")
				verify(clone.play(0) and f.play(0) and clone.save_data()==f.save_data(),"same printed effect")
				verify(f.s.hp==hp and f.s.taken==0,"no health charge")
				verify(f.s.energy==3-book.card(section).cost and f.s.stamps==[2] and f.s.total_played==1,"cost, suit and count")
				verify(f.s.spent==[section] and f.s.hand.size()==count-1+int(h==1),"only 值夜 draws")
				if h==2:verify(f.s.block==4,"点梦 reads a second copy")
				if h==3:verify(f.s.chips==1 and f.s.known_top==section,"铃儿响 prices without removing the top")
				verify(not f.view().has("reply_used"),"no flag in interface")
				f.s.energy=0
				var before=f.save_data()
				if book.card(section).cost>0:verify(not f.play(0) and before==f.save_data(),"no energy")
				else:verify(f.play(0) and f.s.energy==0,"free upgrade")
	for invalid in [5,6.5,"7",8]:
		var bad=opening(0,"",30).save_data()
		bad.rules=invalid
		verify(not Fight.new().load_data(bad),"invalid encounter rule set")
	print("Printed faces  ",checks," checks  ",failed," failures")
	quit(1 if failed else 0)
