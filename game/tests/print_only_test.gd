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

func _initialize():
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
