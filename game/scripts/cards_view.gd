extends RefCounted
## Four paper dyes and five printed borders share a single reading area. The suit stamp
## always lives at the upper right, independent of class and of rarity.

const RANK_NAMES=preload("res://scripts/foundation.gd").RARITIES
const SUIT_NAMES = ["刃", "潮", "星"]
const Light=preload("res://scripts/card_light.gd")
const HUD=preload("res://scripts/sea_hud.gd")

const MASK = Color(0.008, 0.028, 0.051, 0.94)
const CREAM = Color("#fff5df")
const INK = Color("#182031")
const JADE = Color("#9bf5db")
var _printed = {}
var _stock=preload("res://scripts/card_stock.gd").new()
var _tales=preload("res://scripts/card_tales.gd").new()
var terms=preload("res://scripts/cards_terms.gd").new()
var hazards=preload("res://scripts/hazard_view.gd").new()
var _paper_id=""
var _paper_rect=Rect2()
var _marked_art=Rect2()
var _marks={}

func keeps_word(p,index:int,card:Rect2)->bool:
	if index<0 or not card.has_area() or not card.has_point(p.mouse):return false
	if index>=p.fight.s.hand.size() or p.board.sheets._starts.has(index):return false
	# On compact screens an unselected face can cover two adjacent slots.
	# Keep the swipe lanes active until the player selects a face to read.
	if p.pocket and p.selected!=index:return false
	return not terms.pointed(p,p.fight.s.hand[index],card).is_empty()

func hand_notes(p,index:int,card:Rect2):
	if index<0 or not card.has_area() or p.scrub_index>=0 or p.lifting or p._reading_card or p.modal!="":return
	if index>=p.fight.s.hand.size() or p.intel.pinned!="":return
	if p.board.sheets._starts.has(index):return
	var id=p.fight.s.hand[index]
	var notes=hazards.notes(p.fight,index,id,terms)
	var word=terms.pointed(p,id,card)
	if word!="":notes.append(word)
	elif id!="wet" and p.selected==index:notes.append_array(terms.words(p.book.card(id)))
	terms.popup(p,notes,card,true)

func read_notes(p,id:String,card:Rect2,index:int=-1):
	var notes=hazards.notes(p.fight,index,id,terms) if index>=0 else []
	if id!="wet":notes.append_array(terms.words(p.book.card(id)))
	terms.popup(p,notes,card)

# 牌角、桌面与飞行中的邮戳共用同一张圆印。牌面状态只管本张的费用和条件。
var _flag=""
var _lit_spans=[]
var _free_card=false

const FIXED_WORDS=["伤害","否则","明牌","获得","从抽","每费"]
const KEPT_PAIRS=["每有","收回","每点","剩盾","上张","手中","攻击","手里","减少","能量","连出","照抄","消耗","一半","取整","向上","留手","还有","装入","追加","费用","下次","每张","每轮","每次","手牌","剩余","本轮","纯色","响铃","生命","下轮",
	"打出","回合","额外","起手","护盾","本战","失去","连招","集戳","敌人","破绽","移除",
	"抽牌","点伤","付费","零费","敌攻","上限","触发","立即","少有","穿盾","相同","牌堆",
	"点生","点力","首段","不足","每舱","最贵","每剩","最左","最右","下击","首张","扣除","刃牌","潮牌","星牌","首次","合印","追斩","顺爪","燕返","棘甲","洗牌",
	"拓梦","弃牌","每筹","同色","铃声","本场","本局","开始","至少","至多","多抽","置顶","三色","虚弱","墨潮","未用"]

func _fit_copy(p,raw:String,field:Rect2,fs:float,fixed:bool=false)->Array:
	# Balance only when whole clauses would force an unnecessarily tiny face.
	# Keep signs, digits and their unit together; prefer a comma to a verb.
	var count=raw.length()
	var ends=PackedFloat32Array([0.0])
	var splits=PackedFloat32Array([0.0])
	var keep="0123456789"
	var punctuation="，。；！、"
	for n in count:
		var ch=raw[n]
		var after=raw[n+1] if n+1<count else ""
		ends.append(ends[n]+p._width(ch,64)/64.0)
		var loss=8.5
		if n+1==count or ch in punctuation:loss=0
		elif after in punctuation or ch in "+×-" or after=="×":loss=1000
		elif ch in keep and after in "0123456789烬棘戳段封伤盾层次轮张点倍筹铃墨锋羽星梦舱能血力颗攻":loss=1000
		elif ch=="张" and after=="牌" and n>0 and raw[n-1] in keep:loss=1000
		elif ch in "花抽耗每第" and after in keep:loss=1000
		elif after=="时" and n+2<count and raw[n+2]=="，":loss=60
		elif ch+after in FIXED_WORDS:loss=1000
		elif ch+after in KEPT_PAIRS:loss=46
		elif ch in "得抽打施回留加有至每或和能第失清烧少" or ch+after=="点护":loss=14
		elif after in "则每另并再":loss=1.8
		splits.append(loss)
	for span in terms.scan(raw):
		for pos in range(span[0]+1,span[1]):
			splits[pos]=1000.
	var total=ends[count]
	var best=-INF
	var result=[[],0]
	var upper=roundi(fs)
	for lines in range(1,mini(count,6)+1):
		if fixed and best>-INF:break
		var target=total/lines
		var leading=1.12 if lines>=5 else 1.18
		var max_size=mini(upper,floori(minf(field.size.x/target,field.size.y/(1.0+leading*(lines-1)))))
		if max_size<best or max_size<5 or (fixed and max_size<upper):continue
		for size in range(max_size,max_size-1 if fixed else maxi(4,max_size-5),-1):
			if size<best:break
			var limit=field.size.x/size+.002
			var energy={0:0.0}
			var parents=[]
			for row in lines:
				var remaining=lines-row-1
				var possible={}
				var choice={}
				for start in energy:
					for finish in range(start+1,count+1-remaining):
						var length=ends[finish]-ends[start]
						if length>limit:break
						if total-ends[finish]>remaining*limit or splits[finish]>999:continue
						# The narrowest lines can round one pixel over at print
						# size even when the 64-pixel advance estimate fits.
						if (limit-length)*size<2. and p._width(raw.substr(start,finish-start),size)>field.size.x:continue
						var diff=length-target
						var score=energy[start]+diff*diff*.14+splits[finish]
						if lines>1 and finish==count:
							# The binding comes further into the last line.
							if length>limit*.85:score+=(length-limit*.85)*4.8
							if length<=1.95:score+=14.
						if score<possible.get(finish,INF):
							possible[finish]=score
							choice[finish]=start
				parents.append(choice)
				energy=possible
				if energy.is_empty():break
			if not energy.has(count):continue
			# Keep one more point of type on a crowded fan, even where a
			# larger print would leave room to prefer a clause boundary.
			var penalty=minf(upper*.23,.87*energy[count]/lines)
			if upper<=20:penalty=minf(.94 if size<=14 else 1.9,penalty*.56)
			elif size<=14:penalty=minf(.94,penalty)
			var value=size-penalty
			if value>best:
				var rows=[]
				var end=count
				for row in range(lines-1,-1,-1):
					var start=parents[row][end]
					rows.push_front(raw.substr(start,end-start))
					end=start
				best=value
				result=[rows,size]
			if value>size-.95:break
	return result

# In the workshop and the book, the two editions face each other. Give both
# columns the same type size and keep a line boundary between effects whenever
# the paper allows it. Other views (especially the hand) fit independently.
var _peer=""

func paint_edition(p,id:String,r:Rect2,hovered:bool=false):
	var other=id.trim_suffix("+") if id.ends_with("+") else id+"+"
	_peer=p.book.card(other).text
	paint(p,id,r,false,false,hovered)
	_peer=""

func _sentence_rows(p,raw:String,field:Rect2,px:int)->Array:
	var lines=[]
	for part in raw.split("。",false):
		var block=_fit_copy(p,part+"。",field,px,true)
		if block[1]!=px:return []
		lines.append_array(block[0])
	# Respect the same leading and bottom inset as an ordinary card.
	var step=1.12 if lines.size()>=5 else 1.18
	if (1.+step*(lines.size()-1))*px>field.size.y+.001 or "".join(lines)!=raw:return []
	return lines

func _paired_copy(p,raw:String,peer:String,field:Rect2,fs:float)->Array:
	var papers=[_fit_copy(p,raw,field,fs),_fit_copy(p,peer,field,fs)]
	var cap=mini(papers[0][1],papers[1][1])
	if cap<5:return papers
	var size=cap
	# Spend at most two points for a clean sentence break in the comparison
	# panels. Compact sheets already at 16 px or less keep their full size.
	var floor_px=mini(cap,maxi(16,cap-2))
	for px in range(cap,floor_px-1,-1):
		var left=_sentence_rows(p,raw,field,px)
		var right=_sentence_rows(p,peer,field,px)
		if not left.is_empty() and not right.is_empty():
			size=px
			papers=[[left,px],[right,px]]
			break
	for i in 2:
		if papers[i][1]!=size:
			var body=raw if i==0 else peer
			papers[i]=_fit_copy(p,body,field,size,true)
	var taller=maxi(papers[0][0].size(),papers[1][0].size())
	for side in papers:side.append(taller)
	return papers

func _ink_line(p,face:Font,origin:Vector2,line:String,px:int,color:Color,marks:Array,offset:int):
	Light.wash(p,face,origin,line,px,offset,_lit_spans,_flag)
	terms.record(p,face,origin,line,px,color,marks,offset,_paper_id,_paper_rect)

func _print_text(p,raw:String,field:Rect2,fs:float)->void:
	if not p.has_method("_width"):
		p.wrap(field,raw,fs,INK,1)
		return
	# Width changes smoothly as the fan opens. Quantise down to the next
	# pair of pixels to avoid reflowing the same card on every subpixel.
	field.size.x=maxf(4.0,floorf(field.size.x*.5+.001)*2)
	var shape=str(p.get("print_type")==true)+"|"+str(roundi(field.size.x))+"|"+str(roundi(field.size.y))+"|"+str(roundi(fs))+"|"
	var key=shape+raw+"|"+_peer
	if not _printed.has(key):
		if _printed.size()>1800:_printed.clear()
		if _peer=="":
			_printed[key]=_fit_copy(p,raw,field,fs)
		else:
			var pair=_paired_copy(p,raw,_peer,field,fs)
			_printed[key]=pair[0]
			_printed[shape+_peer+"|"+raw]=pair[1]
	var result=_printed[key]
	var size=result[1]
	if size<4:
		p.wrap(field,raw,fs,INK,1)
		return
	var slots=result[2] if result.size()>2 else result[0].size()
	var leading=size*(1.12 if slots>=5 else 1.18)
	var y=field.get_center().y-leading*slots*.5
	# Preserve the printed line breaks. On the 220 × 258 phone stock the
	# optical margin can carry a full-width punctuation mark at the edge.
	var line_box=field
	if p.get("pocket")==true and fs==28. and field.size.x>=194. and field.size.x<=198.:
		line_box=field.grow_individual(4,0,4,0)
	var spans=terms.scan(raw)
	var cursor=0
	var drawing=p.get("ink_run")!=null and (not spans.is_empty() or not _lit_spans.is_empty())
	var saved=p.ink_run if drawing else Callable()
	for line in result[0]:
		if drawing:p.ink_run=_ink_line.bind(spans,cursor)
		p.txt(Rect2(line_box.position.x,y,line_box.size.x,leading),line,size,INK,1)
		if drawing:p.ink_run=saved
		cursor+=line.length()
		y+=leading

func _diamond(p, at: Vector2, radius: float, c: Color, stretch: float = 1.0) -> void:
	var shift = Vector2(0, radius * stretch)
	var side = Vector2(radius, 0)
	p.poly(PackedVector2Array([at - shift, at + side, at + shift, at - side]), c)

func _star(p, at: Vector2, radius: float, c: Color) -> void:
	if radius<1.0:return
	var r = radius
	p.poly(PackedVector2Array([
		at + Vector2(0, -r), at + Vector2(r * 0.18, -r * 0.2),
		at + Vector2(r * 0.83, 0), at + Vector2(r * 0.18, r * 0.2),
		at + Vector2(0, r), at + Vector2(-r * 0.18, r * 0.2),
		at + Vector2(-r * 0.83, 0), at + Vector2(-r * 0.18, -r * 0.2)
	]), c)

func _cost(p,center:Vector2,radius:float,cost:int,hero:int)->void:
	var side=Vector2(radius,radius)
	_stock.apply(p,Rect2(center-side,side*2),hero,"badges")
	p.txt(Rect2(center-side,side*2),str(cost),radius*1.23,JADE if cost==0 else CREAM,1,true)

func stamp(p,center:Vector2,r:float,suit:int)->void:
	var side=Vector2(r,r)
	p.dot(center+Vector2(0,r*.04),r*.954,Color("130f19bb"))
	HUD.icon(p,8+suit,Rect2(center-side,side*2))
	p.txt(Rect2(center-side-Vector2(0,r*.02),side*2),SUIT_NAMES[suit],r*1.00,Color.WHITE,1,true)

func _die(p,center:Vector2,size:float,kind:String,tint:Color)->void:
	var r=size*.49
	var edge=maxf(1.,size*.066)
	if kind=="能力":
		var circle=r*.93
		p.draw_arc(center,circle,0,TAU,21,tint,edge,true)
		_star(p,center,r*.72,tint)
	else:
		# A single pierced lozenge, like the stops on the map's scale.
		_diamond(p,center,r*.63,tint,1.25)
		_diamond(p,center,r*.28,Color("3e2432"),1.26)

func _imprint(p,r:Rect2,hero:int,kind:String,unit:float)->void:
	var f=23. if p.get("pocket")==true and absf(r.size.x-220.)<.1 else minf(r.size.y*.55,unit*.090)
	var mid=r.get_center()-Vector2(0,r.size.y*.154)
	var dye=Color(_stock.PRINT[hero])
	for dir in [-1.,1.]:
		var side=Vector2(dir,0)
		p.line(mid+side*f*1.81,mid+side*f*2.95,Color(dye,.6),maxf(.8,f*.06))
		p.dot(mid+side*f*2.98,maxf(.9,f*.074),dye)
	_die(p,mid-Vector2(f*1.18,0),f*.87,kind,dye)
	p.txt(Rect2(mid-Vector2(f*.5,r.size.y*.46),Vector2(f*2.15,r.size.y*.92)),kind,f,CREAM,1)

func paint_hand(p,id:String,r:Rect2,index:int,selected:bool=false,dimmed:bool=false,hovered:bool=false,flag:String="",active:Array=[],branches:Dictionary={}):
	# The index belongs to this physical copy. Never infer the mark from
	# the name of a card or attach it to the outgoing/discard animation.
	var state=p.fight.s
	var locked=state.get("sealed",-1)==index
	var fire=hazards.fire_state(p.fight,index)
	var clasp=p.board.sheets.clasp
	if locked or fire or clasp.get("slot",-1)==index:
		_marks={"locked":locked,"fire":fire,"clasp":clasp if clasp.get("slot",-1)==index else {}}
	_flag=flag
	_lit_spans=Light.spans(p.book.card(id),active,branches) if flag!="" and id!="wet" else []
	_free_card=index in state.get("gratis",[])
	paint(p,id,r,selected,dimmed,hovered)
	_free_card=false
	_flag=""
	_lit_spans=[]
	_marks={}

func paint(p, id: String, r: Rect2, selected: bool = false, dimmed: bool = false, hovered: bool = false) -> void:
	var card = p.book.card(id)
	terms.begin()
	_paper_id=id
	_paper_rect=r
	if id=="wet":
		hazards.wet(p,self,r,card,selected or hovered)
		return
	var hero = int(card.hero)
	var rank = int(card.rank)
	var power = card.get("kind","card")=="power"
	var kind="能力" if power else "行动"
	var base=Color(_stock.DARK[hero])
	var accent=Color(_stock.PRINT[hero])

	var w = r.size.x
	var h = r.size.y
	var x = r.position.x
	var y = r.position.y
	var unit = minf(w, h * 0.76)
	var corner = unit * 0.071
	var trim = maxf(1.1, unit*.009)
	var inset = unit * 0.043

	var flash = Color("#ffe099") if selected else accent
	var bright = selected or hovered
	var moving = p.get("_motion") != false
	var aw = w - 2.0 * inset
	var compact = w > h * 0.81
	var small=p.get("pocket")==true and absf(w-220.)<.1 and absf(h-258.)<.1
	var ribbon_top = y + h * (.306 if small else (0.380 if compact else 0.422))
	var ribbon_h = minf(h * 0.159, w * 0.208)
	var body_top = ribbon_top + ribbon_h
	var foot_h = 33. if small else minf(unit * 0.182, h * 0.127)
	var foot_top = r.end.y - foot_h
	var art_box = Rect2(x + inset, y + inset, aw, ribbon_top - y - inset)
	_marked_art=Rect2(x+.55,art_box.position.y,w-1.10,art_box.size.y-2.)
	p.box(Rect2(r.position + Vector2(0, unit * 0.026), r.size), Color(.046,.027,.035,.42), Color.TRANSPARENT, corner)
	if bright:
		var pulse = 0.45 + 0.17 * sin(float(p.t) * 4.0) if moving else 0.5
		p.box(r.grow(unit * 0.036), Color(flash, pulse * 0.44), Color(flash, pulse * 0.44), corner + 4, trim)
		p.box(r.grow(unit * 0.016), Color.TRANSPARENT, flash, corner + 2, trim * 1.60)
	p.box(r.grow(-unit*.015),base,base,corner,trim)
	p.card_art(art_box,hero,int(card.art))
	if rank==4 and moving:_tales.paint(p,art_box,hero,int(card.art),p.t)
	var field=Rect2(x+inset,body_top,aw,foot_top-body_top)
	_stock.apply(p,field.grow_individual(.4,1.5,.4,.5),hero,"field")
	if not _marks.is_empty():hazards.mark(p,_marked_art,_marks.locked,_marks.fire,_marks.clasp)
	_stock.apply(p,Rect2(x+inset,ribbon_top-1,aw,ribbon_h+2),hero,"ribbon")
	_stock.apply(p,r,rank,"frame")
	p.txt(Rect2(x+w*.201,ribbon_top,w*.598,ribbon_h),card.name,30. if small else minf(ribbon_h*.66,w*.128),JADE if id.ends_with("+") else CREAM,1,true)
	var body_font = minf(w * 0.104, h * (0.095 if compact else 0.08))
	if card.text.length()<12 and _peer.length()<12:
		body_font = minf(w * 0.12, h * (0.115 if compact else 0.086))
	if small:
		_print_text(p,card.text,field.grow_individual(-4,-2,-4,-3),28.)
	else:
		# 186 × 249 的手牌沿用固定画框，给第四行留出上下各两点余量。
		var fan=w/h>.735 and w/h<=.81
		var pad=unit*(.018 if fan else .031)
		_print_text(p,card.text,field.grow_individual(-inset*1.02,-pad,-inset*1.02,-pad-unit*.005),body_font)
	var footer=Rect2(x,foot_top-1,w,foot_h)
	_imprint(p,footer,hero,kind,unit)
	var cost_r = minf(w*.121,h*.103)
	_cost(p, Vector2(x + cost_r * 1.080, y + cost_r * 1.082), cost_r, 0 if _free_card else int(card.cost), hero)
	stamp(p,Vector2(r.end.x-cost_r*1.08,y+cost_r*1.082),cost_r,int(card.suit))
	Light.rim(p,r,_flag,unit)
	Light.glint(p,Vector2(x+cost_r*1.08,y+cost_r*1.082),unit,_flag)
	if dimmed:
		p.box(r.grow(-trim), Color(0.02,0.04,0.09,0.32), Color.TRANSPARENT, corner)
