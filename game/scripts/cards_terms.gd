extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## 只从已翻开的牌面取词，不查其它卡位或未得的信物。
const INK=Color("982f21")
const GOLD=Color("f7ce85")
const PAPER=Color("fff0d1")
const BASE=Color("10252a")
const HAND_TOP=156.
const HAND_BOTTOM=548.
const COMMON={
	"刃牌":"右上角盖着刃戳的牌。花色和牌的费用、稀有度无关。",
	"潮牌":"右上角盖着潮戳的牌。花色和牌的费用、稀有度无关。",
	"星牌":"右上角盖着星戳的牌。花色和牌的费用、稀有度无关。",
	"主敌":"多人战中只看领头的敌人，不算同伴和部位。",
	"上张刃牌":"只看本轮刚打出的那张牌。它得是刃牌，且还能收回。",
	"上轮":"只看刚结束的那一轮。第一轮没有上轮记录。",
	"向上取整":"当前有奇数点墨时，取较大的一半。例如有3墨就消耗2墨。",
	"收回":"把本轮已打出的刃牌拿回手中。已移除或留待下轮收回的牌不算。再打仍要付费。",
	"本轮已收回刃牌":"本轮拿回过打出的刃牌。抽到同名牌不算。",
	"紧接刃牌":"本轮上一张刚打出的是刃牌。中间不能出别的牌。",
	"压舱":"敌人行动后，每剩1点护盾就能存1舱。上限可叠加。存进舱的盾不能再保留。",
	"上轮挡住全部攻击":"上一轮敌人出过手，且没打掉你的生命。敌人没进攻时不算。",
	"照抄":"看手里的其他牌。立刻得到指定牌的留手效果，那张牌仍在手里。",
	"沉底":"把明牌移到抽牌堆最下面。只剩一张时，牌顶不变。",
	"折返":"本轮最近三张牌，两头同色，中间不同。如刃、潮、刃。算上正在打的这张。",
	"主敌将连击":"主敌的招式至少打两次，且还没有被打断。",
	"上轮未失血":"上一轮没有扣过生命。第一轮不会触发。",
	"留手":"写着「留到轮末」的牌。锁住或着火的不算。照抄后仍能留手。",
	"下轮效果":"已存下的护盾、能量、抽牌、穿盾伤害或要收回的牌。还在手里的不算。",
	"明牌":"已亮出的牌堆顶牌。打出前亮着的牌决定这次效果。",
	"紧接零费牌":"上一张打出的牌费用为零。合印不计入出牌。",
	"留到轮末":"轮末还在手中才生效，随后弃掉。锁住或烧掉的牌不算。",
	"余牌":"数手里还剩几张，不算正在打的这张。",
	"下轮收回本牌":"打出后暂存。下轮先拿回再抽牌。",
	"下轮":"下一轮开始时生效。照抄到的效果立即生效。",
	"回能":"立即获得能量，能超过本轮的起始值。",
	"护盾":"每点挡1点伤害，挡不住穿盾伤害。轮末通常清空。",
	"手牌":"手里最多10张牌。数剩余手牌时，刚打的这张不算。",
	"首张牌":"本轮打出的第一张牌。合印不算出牌。",
	"前2张牌":"本轮打出的第一张或第二张牌。",
	"能量为零":"先付牌费。算到这句时，手上没有能量才生效。",
	"先手":"本轮打出的第一张牌。合印不算出牌。",
	"牌击":"用牌直接打出的伤害，受力量和破绽影响。刃戳加强首击，追斩另算。",
	"下次牌击":"下次用牌直接攻击时生效。加伤只加第一段，多打一次则追加一段。",
	"半血":"生命上限的一半。恰好剩一半，也算在内。",
	"力量":"每点力量让每段牌击多造成1点伤害。",
	"破绽":"牌击的伤害提高一半，零头舍去。",
	"虚弱":"敌人基础攻击减少25%，最低1伤。",
	"穿盾":"越过护盾，直接扣生命。",
	"剩盾":"接完敌人的招，身上还留下的盾。",
	"最多留40盾":"先按原盾值打伤害，再扣掉超过40的盾。之后仍能添盾。",
	"受击":"敌人打中一段就算一次，盾挡住也算。",
	"领队":"只看主敌本轮是否进攻，同伴的攻击不算。",
	"零费":"打这张牌不花能量。",
	"付费牌":"打出时要花能量的牌。",
	"置顶":"放到抽牌堆顶。指定首张时，从牌顶往下找。",
	"本战移除":"打出后移出牌堆，下一战归还。只留到轮末不会移除。",
	"能力":"打出后本战不再抽到。持续效果留到战斗结束，同名可叠加。",
	"已出牌":"本轮在这张之前打出的牌，不算这张。",
	"已出刃":"本轮在这张之前打出的刃牌，改过花色的按新花色算。",
	"已出零费":"本轮在这张之前打出的零费牌。",
	"上张":"本轮在这张之前刚打出的牌。首张牌没有上张。",
	"同色戳":"照这张牌出手时的花色再盖戳。",
	"异色":"和本轮上一张打出的牌花色不同。第一张不算。",
	"集戳":"每三枚邮戳结算一次。同色增强下张牌，三色立即发动合印。",
	"本牌集戳":"轮到这张牌时已有两枚戳，正好补齐一组。",
	"纯色":"三枚邮戳花色相同，下张牌的邮戳加成翻倍。",
	"截击":"本轮先于护盾挡伤，反弹挡下的一半，零头进一。",
	"三色":"刃、潮、星各一枚，集齐时立即发动合印。",
	"合印":"三枚邮戳各不相同时，自动发动一次角色招式。按 Q 查看。",
	"刃戳":"两枚刃戳让下张牌首次牌击多4伤，三枚多8伤。",
	"潮戳":"两枚潮戳让下张牌首次得盾多4点，三枚多8点。",
	"星戳":"两枚星戳让下张牌打出后多抽1张，三枚多抽2张。",
	"锋":"刃牌结算后蓄1锋。每满4锋，花掉4锋自动追斩。",
	"追斩":"造成7点伤害，获得2点护盾。追斩不算牌击。",
	"羽":"最多留6羽。羽不够仍能出牌，只跳过要花羽的那一项。",
	"燕返":"立即追斩。下张牌和第二枚戳同色时再追斩一次。",
	"棘":"每段受击都照棘值反伤，轮末通常减半。",
	"舱":"最多装24舱，留到下轮。回澜炮将至多4舱转成盾。",
	"入舱":"从现有的盾里扣。移进船舱的那部分不再挡伤。",
	"回澜炮":"至多将4舱转成护盾。按盾值开炮，最多12伤。",
	"拓梦":"立刻抄一次最左的留手效果。没有就按墨量打穿盾伤，最多6伤。",
	"墨":"敌人行动前，当前目标每墨受1点穿盾伤。轮末通常减2墨。",
	"复制墨":"照现有墨量再添一份。上限只算新添的墨。",
	"铃":"出零费牌得1铃。每满4铃自动响铃，每轮至多自动响两次。",
	"响铃":"每响一次回1能、抽1张。牌上写的立即响铃不花铃。",
	"筹":"用牌获得，最多8筹，能留到下轮。牌上会写明花几筹。",
	"顺爪":"抽1张，本轮免费。如果本来就零费，额外得2筹。"
}
const ALIASES={
	"每段受击":"受击","不同色":"异色","已出过牌":"已出牌","已打出":"已出牌","本轮此前":"已出牌",
	"付费":"付费牌","零费牌":"零费",
	"纯色集戳":"纯色","下轮收益":"下轮效果","留手牌":"留手",
	"连出刃、非刃、刃":"折返","连出潮、非潮、潮":"折返","连出星、非星、星":"折返",
	"接异色":"异色","与上张异色":"异色","与上张不同色":"异色",

	"舱量":"舱","能力牌":"能力","剩余手牌":"手牌"
}
var TERMS=COMMON.duplicate()
var _by_first={}
var _cache={}
var _rows=[]
var _frame=-1
var last_box=Rect2()
var last_terms=[]

var _aliases=ALIASES.duplicate()
var match_draws=false

func _init(extra:Dictionary={},aliases:Dictionary={}):
	TERMS.merge(preload("res://scripts/courier_prints.gd").TERMS)
	TERMS.merge(preload("res://scripts/harbour_prints.gd").TERMS)
	TERMS.merge(preload("res://scripts/card_links.gd").TERMS)
	TERMS.merge(extra,true)
	if Tune.enabled:
		TERMS["锋"]=TERMS["锋"].replace("1锋","%d锋"%Tune.courier(0,"blade",1))
		TERMS["追斩"]=TERMS["追斩"].replace("7点伤害","%d点伤害"%Tune.courier(0,"flash",7)).replace("2点护盾","%d点护盾"%Tune.courier(0,"guard",2))
		TERMS["回澜炮"]=TERMS["回澜炮"].replace("12伤","%d伤"%Tune.courier(1,"cannon",12))
		TERMS["拓梦"]=TERMS["拓梦"].replace("6伤","%d伤"%Tune.courier(2,"splash",6))
		TERMS["顺爪"]=TERMS["顺爪"].replace("2筹","%d筹"%Tune.courier(3,"flip",2))
		TERMS["墨"]=TERMS["墨"].replace("2墨","%d墨"%Tune.courier(2,"fade",2))
		TERMS["铃"]=TERMS["铃"].replace("1铃","%d铃"%Tune.courier(3,"bead",1))
		TERMS["响铃"]=TERMS["响铃"].replace("1能","%d能"%Tune.courier(3,"refill",1)).replace("1张","%d张"%Tune.courier(3,"ring",1))
	_aliases.merge(aliases,true)
	match_draws=TERMS.has("抽牌")
	for token in TERMS.keys()+_aliases.keys():
		if not _by_first.has(token[0]):_by_first[token[0]]=[]
		_by_first[token[0]].append(token)
	for ch in _by_first:
		_by_first[ch].sort_custom(func(a,b):return a.length()>b.length())

func scan(text:String)->Array:
	if _cache.has(text):return _cache[text]
	var marks=[]
	var pos=0
	while pos<text.length():
		var start=pos
		if text.substr(pos,2) in ["恢复","回复"]:
			var stop=pos+2
			while stop<text.length() and text[stop].is_valid_int():stop+=1
			if stop>pos+2 and text.substr(stop,3)=="点能量":
				pos=stop+3
				marks.append([start,pos,"回能"])
				continue
		if text[pos]=="回" and pos+2<text.length() and text[pos+1].is_valid_int():
			var end=pos+2
			while end<text.length() and text[end].is_valid_int():end+=1
			if end<text.length() and text[end]=="能":
				pos=end+1
				if pos<text.length() and text[pos]=="量":pos+=1
				marks.append([start,pos,"回能"])
				continue
		if match_draws and text[pos]=="抽":
			var stop=pos+1
			while stop<text.length() and text[stop].is_valid_int():stop+=1
			if stop>pos+1 and text.substr(stop,1)=="张":
				pos=stop+1
				if text.substr(pos,1)=="牌" and text.substr(pos,2)!="牌击":pos+=1
				marks.append([start,pos,"抽牌"])
				continue
		for token in _by_first.get(text[pos],[]):
			if text.substr(pos,token.length())==token:
				pos+=token.length()
				marks.append([start,pos,_aliases.get(token,token)])
				break
		if start==pos:pos+=1
	_cache[text]=marks
	return marks

func words(card:Dictionary)->Array:
	var result=[]
	for span in scan(card.text):
		if not span[2] in result:result.append(span[2])
	# The specific entry already explains when it resolves. The shorter
	# phrase remains individually inspectable on the printed line.
	if "留到轮末" in result or "下轮收回本牌" in result:result.erase("下轮")
	if card.kind=="power" and "能力" not in result:result.append("能力")
	# Hover always resolves the printed word. Keep the comparison column about the
	# distinctive terms when a hand already contains several special effects.
	if result.size()>3:result.erase("护盾")
	if result.size()>3:result.erase("手牌")
	return result

func begin():
	var now=Engine.get_frames_drawn()
	if now==_frame:return
	_frame=now
	clear_layer()

func clear_layer():
	_rows.clear()
	last_box=Rect2()
	last_terms=[]

func record(p,face:Font,origin:Vector2,text:String,px:int,color:Color,marks:Array,start:int,id:String,card:Rect2,highlight:Color=INK):
	# Preserve the line's original origin and fitted font size. The same
	# boundaries are used by the desktop and native-size device painters.
	var cursor=0
	var native=p.pocket and absf(p.ink_plane.x.y)<=.0001
	for mark in marks:
		var lo=maxi(mark[0]-start,0)
		var hi=mini(mark[1]-start,text.length())
		if lo>=hi:continue
		if lo>cursor:
			p.draw_string(face,origin+Vector2(p._width(text.left(cursor),px),0),text.substr(cursor,lo-cursor),HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
		var at=origin+Vector2(p._width(text.left(lo),px),0)
		var part=text.substr(lo,hi-lo)
		p.draw_string(face,at,part,HORIZONTAL_ALIGNMENT_LEFT,-1,px,highlight)
		var box=Rect2(at-Vector2(0,face.get_ascent(px)),Vector2(p._width(part,px),face.get_height(px)))
		if native:box=p.ink_plane.affine_inverse()*box
		_rows.append([id,card,Rect2(box.position-card.position,box.size),mark[2]])
		cursor=hi
	if cursor<text.length():
		p.draw_string(face,origin+Vector2(p._width(text.left(cursor),px),0),text.substr(cursor),HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func pointed(p,id:String,card:Rect2)->String:
	if p.get("_touch_mode")==true or not p.hover(card):return ""
	var local=p.mouse-card.position
	for row in _rows:
		if row[0]==id and row[1].is_equal_approx(card) and row[2].has_point(local):return row[3]
	return ""

func _label_width(p,keys:Array)->float:
	var width=99.
	for word in keys:
		width=maxf(width,ceilf(maxf(p._width(word,24),p.brush_font.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x))+4.)
	return width

func _heights(p,keys:Array,width:float)->Array:
	var heights=[]
	var body=width-49.-_label_width(p,keys)
	var gap=13. if keys.size()>=5 else 17.
	for word in keys:
		heights.append(maxf(55.,p.lines_for(TERMS[word],body,22).size()*30.+gap))
	return heights

func sheet(p,keys:Array,area:Rect2):
	if keys.is_empty():return
	var heights=_heights(p,keys,area.size.x)
	var height=heights.reduce(func(a,b):return a+b,18.)
	var r=Rect2(area.position+Vector2(0,(area.size.y-height)*.5),Vector2(area.size.x,height))
	last_box=r
	last_terms=keys.duplicate()
	p.box(r.grow(3),Color("080f18c0"),Color.TRANSPARENT,14)
	p.box(r,BASE,Color("c19059"),12,2)
	p.box(r.grow(-6),Color.TRANSPARENT,Color("9c754666"),8,1)
	var y=r.position.y+9
	var label_width=_label_width(p,keys)
	for j in keys.size():
		var row=Rect2(r.position.x+18,y,r.size.x-36,heights[j])
		if j>0:p.line(row.position,Vector2(row.end.x,row.position.y),Color("e4be7c4d"),1.)
		p.txt(Rect2(row.position,Vector2(label_width,row.size.y)),keys[j],24,GOLD,1,true)
		p.wrap(row.grow_individual(-label_width-13.,0,0,0),TERMS[keys[j]],22,PAPER)
		y+=row.size.y

func _popup_rect(p,keys:Array,card:Rect2,hand:bool)->Rect2:
	var width=353.+_label_width(p,keys)
	var height=_heights(p,keys,width).reduce(func(a,b):return a+b,18.)
	var bottom=minf(HAND_BOTTOM,card.position.y-18)
	# Grow across the open space between the two HUD rails before trying
	# to place a tall sheet above a raised card. Keep the text size fixed.
	while hand and height>bottom-HAND_TOP and width<p.w-840.:
		width=minf(width+60.,p.w-840.)
		height=_heights(p,keys,width).reduce(func(a,b):return a+b,18.)
	var x=card.get_center().x-width*.5
	var y=card.get_center().y-height*.5
	var right=card.end.x+20
	var left=card.position.x-width-20
	if hand:
		# Leave the hand, the stamp rail and the drag boundary free.
		y=bottom-height
		x=clampf(x,420.,p.w-width-420.)
	elif right+width<=p.w-22 and (left<22 or card.get_center().x<p.w*.5):
		x=right
	elif left>=22:x=left
	elif card.position.y>height+40:y=card.position.y-height-16.
	else:y=card.end.y+16.
	return Rect2(clampf(x,16.,p.w-width-16.),clampf(y,HAND_TOP if hand else 86.,p.h-height-16.),width,height)

func popup(p,keys:Array,card:Rect2,hand:bool=false):
	if keys.is_empty():return
	sheet(p,keys,_popup_rect(p,keys,card,hand))

func peek(p,center_y:float)->bool:
	if p.get("_touch_mode")==true:return false
	for row in _rows:
		if p.hover(row[1]) and row[2].has_point(p.mouse-row[1].position):
			# In a gallery, use the space above the cards. The next card
			# and all its purchase / selection controls stay visible.
			var width=clampf(p._width(TERMS[row[3]],22)+_label_width(p,[row[3]])+75.,552.,968.)
			var left=clampf(row[1].get_center().x-width*.5,126.,p.w-width-126.)
			sheet(p,[row[3]],Rect2(left,center_y-37,width,74))
			return true
	return false
