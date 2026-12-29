extends RefCounted
## Small cloisonné badges live at the affected side's gauge. The slot id is
## stable even when a lock vanishes while another debuff is being inspected.
enum {FRAGILE, WEAKENED, LOCKED, KINDLED, WET, DRAINED, BOUND, ASH,
	OPEN=16, WEAK, RAGE, DULL, STOPPED, ANSWER}
const NIGHT=Color("151727")
const IVORY=Color("fff0cf")
const GOLD=Color("f2c575")
const SHADE=Color("0a0714ab")
const DESIGN={
	"split":["ffa279","843226","M13 9L27 4 21 21 30 22 19 39Q12 31 13 9ZM34 4L51 10Q52 44 30 56L33 35 25 34 39 16 31 17Z"],
	"sword":["d8afff","472754","M9 48L20 37 15 31 19 27 24 31 31 24 34 32 30 37 36 42 32 47 26 41 15 54ZM31 19L45 5 56 4 54 16 39 30 43 17Z"],
	"lock":["f7d494","704023","M13 25H18V19A14 14 0 0 1 46 19V25H51L55 49 32 59 9 49ZM24 25H40V19A8 8 0 0 0 24 19ZM28 38A5 5 0 1 1 36 38L39 48H25Z"],
	"fire":["ff994a","8e271d","M32 58Q3 55 13 23L23 33Q19 12 35 3 32 17 45 24L48 15Q70 47 39 58 50 42 32 32 34 41 26 44 22 50 32 58Z"],
	"drop":["8fdcff","164768","M32 3Q58 33 51 45A21 21 0 0 1 13 45Q7 33 32 3ZM17 32H47L32 42ZM18 36L32 47 46 36V50H18Z"],
	"bolt":["ffc672","774630","M32 6H49L33 25H50L17 57 25 34H10Z"],
	"hand":["e3c4fe","51345b","M4 22L15 16 23 51 15 54ZM20 11L32 9 30 51 25 50ZM38 9L60 14 52 53 31 49ZM40 28L52 31 51 36 39 33Z"],
	"ash":["f7b298","64322b","M10 6L43 9 51 16 48 31 40 29 43 21 29 28 24 46 12 42ZM39 39L52 36 50 46 42 50ZM24 50L32 46 35 54 27 58Z"],
	"rose":["ff8e83","73212b","M31 2L37 15 52 11 48 25 61 32 48 39 52 53 37 49 31 61 25 49 10 53 14 39 2 32 14 25 10 11 25 15ZM22 32L31 45 40 32 31 19Z"],
	"rage":["ffba76","752b20","M9 32L32 6 55 32 40 26 40 55 24 55 24 26Z"],
	"dull":["94dfff","244967","M9 32L32 58 55 32 40 38 40 9 24 9 24 38Z"],
	"break":["80e8d7","145249","M11 14L17 8 32 23 47 8 53 14 39 31 53 48 47 55 32 39 17 55 11 48 25 31Z"],
	"hook":["f5b872","823629","M20 7H44L40 17H32V23Q61 28 49 47 35 66 12 51L5 42 21 41 19 46Q37 54 42 40 44 28 22 29L26 15H17Z"]}
var cache={}

func _stamp(key:String):
	if cache.has(key):return cache[key]
	var d=DESIGN[key]
	var svg="""<svg width="128" height="128" viewBox="0 0 80 80" xmlns="http://www.w3.org/2000/svg">
	<defs><linearGradient id="rim" x2=".2" y2="1"><stop stop-color="#ffefaa"/><stop offset=".38" stop-color="#ad6434"/><stop offset=".76" stop-color="#ffdfa0"/><stop offset="1" stop-color="#99582e"/></linearGradient>
	<linearGradient id="wax" x2="0" y2="1"><stop stop-color="#%s"/><stop offset="1" stop-color="#150f23"/></linearGradient>
	<linearGradient id="leaf" x2="0" y2="1"><stop stop-color="#fff6cc"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>
	<path d="M40 2L65 9 76 25 75 56 58 73 40 78 22 73 5 56 4 25 15 9Z" fill="url(#wax)" stroke="url(#rim)" stroke-width="4"/>
	<path d="M14 42V25L22 16 40 11 58 16" fill="none" stroke="#ffefcf" opacity=".36" stroke-width="1.5"/>
	<path transform="translate(11 12) scale(.91)" d="%s" fill-rule="evenodd" fill="url(#leaf)" stroke="#291320" stroke-linejoin="round" stroke-width="1.6"/>
	</svg>"""%[d[1],d[0],d[2]]
	var image=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	cache[key]=ImageTexture.create_from_image(image)
	return cache[key]

static func _add(out:Array,id:int,key:String,title:String,n:int,duration:String,body:String):
	out.append({"id":id,"key":key,"name":title,"count":n,"time":duration,"text":body,"color":Color(DESIGN[key][0])})

static func collect(s:Dictionary,book)->Array:
	var out=[]
	if s.get("fragile",0)>0:_add(out,FRAGILE,"split","易伤",1,"本轮","敌人每段攻击提高25%，向上取整。招式上的数字已算在内。")
	if s.get("weakened",0)>0:_add(out,WEAKENED,"sword","虚弱",1,"本轮","你打牌造成的伤害降低25%，每段最低1点。反击和轮末墨伤不变。")
	var lock=s.get("sealed",-1)
	if lock in range(s.hand.size()):_add(out,LOCKED,"lock","锁牌",0,"集戳解锁","「"+book.card(s.hand[lock]).name+"」不能打出，留到轮末也不生效。")
	var fire=s.get("kindled",-1)
	if fire in range(s.hand.size()):_add(out,KINDLED,"fire","着火",0,"本轮","手中的「"+book.card(s.hand[fire]).name+"」被点燃。"+("现在结束回合会烧毁它。" if s.get("threat",{}).get("pending",false) else "此刻收手能保住它。"))
	if "wet" in s.hand:_add(out,WET,"drop","湿信",0,"本轮","少抽一张，换来一封湿信。集齐三色可洗去湿信并补抽一张。")
	var acts=s.get("last_attack",{}).get("actions",[])
	if acts is Array and not acts.is_empty() and acts[0] is Dictionary:
		var drain=acts[0].get("drain",0)
		var bound=acts[0].get("bind",0)
		if drain is int and drain>0:_add(out,DRAINED,"bolt","失能",drain,"本轮起手","敌人让你少了%d点能量，已从本轮起手能量扣除。"%drain)
		if bound is int and bound>0:_add(out,BOUND,"hand","少抽",bound,"本轮起手","敌人让你本轮起手少抽了%d张牌。"%bound)
	if s.get("singed_count",0)>0:_add(out,ASH,"ash","烧毁",s.singed_count,"本战","有%d张牌被烧毁。战斗结束后归还牌组。"%s.singed_count)
	var team="敌方全体" if s.get("has_squad",false) else "敌方"
	if s.get("foe_open",0)>0:_add(out,OPEN,"rose","破绽",s.foe_open,"余%d轮"%s.foe_open,team+"受到的牌击伤害提高50%。多段攻击每段都算。")
	if s.get("foe_weak",0)>0:_add(out,WEAK,"sword","虚弱",s.foe_weak,"余%d轮"%s.foe_weak,team+"的基础攻击降低25%。招式上的数字已算在内。")
	if s.foe_hp<=0 or s.get("life_bar",{}).get("down",false):return out
	var rage=s.get("rage",0)
	if rage>0:_add(out,RAGE,"rage","蓄势",rage,"本战","主敌每段基础攻击增加%d点。"%rage)
	if rage<0:_add(out,DULL,"dull","减攻",-rage,"本战","主敌每段基础攻击降低%d点。"%(-rage))
	if "打断" in str(s.get("intent","")):_add(out,STOPPED,"break","打断",0,"本轮","主敌这招已被打断。继续出牌仍可能改变结果。")
	var counter=s.get("response",{})
	if not counter.is_empty():
		_add(out,ANSWER,"hook" if counter.pending else "break",counter.title,0,"第二阶段",counter.rule)
		out.back().label=counter.short
	return out

static func enemy_space(p,s:Dictionary)->Rect2:
	if s.get("has_squad",false):return Rect2()
	var count=0
	for item in collect(s,p.book):
		if item.id>=OPEN:count+=1
	if count==0:return Rect2()
	var span=count*58+(128 if not s.get("response",{}).is_empty() else 0)
	return Rect2(p.w-26.-span,147 if p.book.is_boss(s.enemy) else 162,span,52)

func paint(p,s:Dictionary,rows:Array):
	var own=0
	var foe=0
	var high=p.book.is_boss(s.enemy)
	var baseline=(147 if high else 162)+(0 if s.status.is_empty() and s.get("known_top","")=="" and s.get("talent",-1)<0 else 33)
	for item in rows:
		var hostile=item.id>=OPEN
		var i=foe if hostile else own
		var y=(68 if s.has_squad else (147 if high else 162)) if hostile else baseline
		var x=p.w-26.-(i+1)*58. if hostile else 28.+i*58.
		var slot=Rect2(x,y,54,52)
		if item.has("label"):
			var span=128.
			var band=Rect2(x-span+7,y+5,span,37)
			p.box(band,NIGHT,item.color,8,1.4)
			p.txt(band.grow_individual(-6,0,-12,0),item.label,19,item.color,1,true)
			p.hit(Rect2(band.position,Vector2(span-7,37)),"condition",item.id)
		if hostile:foe+=1
		else:own+=1
		var hovered=p.hover(slot) or (p.intel.pinned=="condition" and p.intel.pin_slot==item.id)
		var box=Rect2(slot.position+Vector2(1,1),Vector2(46,46))
		if hovered:box=box.grow(2)
		var emblem=_stamp(item.key)
		if emblem:
			p.draw_texture_rect(emblem,Rect2(box.position+Vector2(.8,2.),box.size),false,SHADE)
			p.draw_texture_rect(emblem,box,false,Color(1.3,1.2,1.1) if hovered else Color.WHITE)
		if item.count>0:
			var wide=24 if item.count<10 else 32
			var c=slot.end-Vector2(11,12)
			p.box(Rect2(c-Vector2(wide*.5,11),Vector2(wide,22)),NIGHT,item.color,6,1.3)
			p.txt(Rect2(c-Vector2(wide*.5,13),Vector2(wide,26)),str(item.count),18,IVORY,1,true)
		p.hit(slot,"condition",item.id)
	if s.has_squad and foe>0:p.txt(Rect2(p.w-106-58*foe,71,76,50),"敌方",21,GOLD,2,true)
