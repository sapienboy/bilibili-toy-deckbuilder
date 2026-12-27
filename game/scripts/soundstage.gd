extends RefCounted
## 只挑选已经入库的曲目。宿主负责循环、交叉淡化和音量控制。
## 十八位守门人各有开场曲，第二幕接同海域另一支。水下邮局单独连播。
const PAIRS={
	11:["boss11","boss100"],100:["boss100","boss101"],101:["boss101","boss11"],
	12:["boss12","boss102"],102:["boss102","boss103"],103:["boss103","boss12"],
	13:["boss13","boss105"],104:["boss104","boss13"],105:["boss105","boss104"],
	14:["boss14","boss107"],106:["boss106","boss14"],107:["boss107","boss106"],
	15:["boss15","boss108"],108:["boss108","boss109"],109:["boss109","boss15"],
	16:["boss16","boss111"],110:["boss110","boss16"],111:["boss111","boss110"]
}
const TITLES={
	112:"明早来取",11:"长堤第三声",100:"吞金的钟腹",101:"静潮结界",
	12:"千帆齐举",102:"日光两端",103:"裁云一剪",
	13:"台上另一个我",104:"朝暮换面",105:"月下金针",
	14:"借来的一刻",106:"沙流逆转",107:"给昨天的判词",
	15:"鲸心沉入长夜",108:"船冢回响",109:"引梦人的星灯",
	16:"天海倒悬",110:"冻住的怒涛",111:"万灯连城"
}
const SEAS=[
	["harbor","moor"],["route","storm"],["letter","subsea"],
	["route","moor"],["eclipse","subsea"],["letter","storm"]
]
const FIELD=["field0","field1","field2","field3"]
# 相对 -18.7 LUFS 基准的修整量。长尾低频较多的曲目保留余量给角色出招。
const TRIM={
	"boss11":.4,"boss12":-.5,"boss13":-.5,"boss16":.8,"boss100":-.1,
	"boss101":.4,"boss102":-.4,"boss103":-.5,"boss105":-.8,"boss106":1.2,
	"boss107":.4,"boss108":.7,"boss111":.2,
	"field0":.22,"field1":.35,"field2":-.36,"field3":.12,
	"boss14":-.32,"boss15":.62,"boss104":.11,"boss109":-.44,"boss110":-.68,
	"harbor":-.9,"route":.0,"letter":.0,"eclipse":-.6
}

static func pair(id:int)->Array:
	return PAIRS.get(id,[]).duplicate()

static func title(id:int)->String:
	return TITLES.get(id,"")

# gain 与 bed_gain 均为相对各自总线的分贝，ramp 以秒计。同名流继续走当前播放位置。
static func _cue(track:String,bed:String,gain:float,bed_gain:float,ramp:float)->Dictionary:
	return {"track":track,"bed":bed,"gain":gain+float(TRIM.get(track,0.)),
		"bed_gain":bed_gain-(.85 if bed=="subsea" else 0.),"ramp":ramp}

static func field(hero:int)->String:
	return FIELD[clampi(hero,0,FIELD.size()-1)]

static func pick(p)->Dictionary:
	if p.modal=="listening":
		var room=p.album_room
		var index=preload("res://scripts/menagerie.gd").base(room.keeper)-11
		return _cue(PAIRS[room.keeper][room.side],SEAS[index][1],-2.6,-18.4,.68)
	# 过场沿用信件与深海的旧曲，翻页不重新起奏。
	if p.modal=="reel":
		if p.reel_id==1:return _cue("eclipse","subsea",-5.6,-14.1,1.26)
		return _cue("letter","moor",-5.5,-16.4,1.13)
	if p.screen=="archive":return _cue("letter","moor",-6.1,-18.,1.15)
	if p.screen=="crew":return _cue("route","moor",-6.3,-17.5,.82)
	if p.screen!="run" or p.v==null or p.v.d.is_empty():
		return _cue("route","moor",-4.2,-14.4,1.12)
	var d=p.v.d
	var stage=d.get("stage","")
	var chapter=clampi(int(d.get("chapter",1)),1,3)
	var zone=int(d.get("map_id",-1))
	if d.get("chapter",0)==4:
		if stage=="battle":
			# One continuous 24-bar score. Each new impression changes the
			# distance to the water, without restarting the musical phrase.
			var strike=clampi(int(p.fight.s.get("phase",1))-1,0,2) if p.fight else 0
			return _cue("boss112","subsea",[-3.4,-2.75,-2.25][strike],[-16.5,-19.,-22.][strike],.63)
		return _cue("letter" if stage=="ending" or d.get("seal_lifted",false) else "eclipse","moor",-5.1,-15.5,.94)
	if stage=="region" or zone not in range(6):
		if chapter==3:return _cue("eclipse","subsea",-4.65,-12.8,1.18)
		return _cue("route","moor" if chapter==1 else "storm",-4.35,-14.4,.97)
	var music=SEAS[zone][0]
	var bed=SEAS[zone][1]
	var page=d.get("page",{})
	if stage=="battle":
		var enemy=int(page.get("enemy",-1))
		if PAIRS.has(enemy):
			var second=p.fight!=null and p.fight.s.get("enemy",-1)==enemy and p.fight.s.get("phase",1)>=2
			return _cue(PAIRS[enemy][int(second)],bed,-1.96 if second else -2.8,-18.7 if second else -17.4,.76 if second else .65)
		var elite=page.get("elite",false)
		return _cue(field(int(d.hero)),bed,-2.84 if elite else -3.74,-13.9 if elite else -15.4,.64)
	if stage=="ending":
		return _cue("letter" if page.get("won",false) else "eclipse",bed,-5.1,-16.1,1.25)
	# 改牌、移除和取消是同一次交易。读出上一个页面，连同它的环境声一起保留。
	if stage=="deckpick":page=d.get("previous",{}).get("page",page)
	var kind=page.get("kind","")
	match kind:
		"shop":return _cue("harbor","moor",-4.5,-12.4,.78)
		"camp":return _cue("harbor",bed,-5.6,-15.8,1.1)
		"story":return _cue("eclipse",bed,-4.15,-12.8,.70)
		"letter","talent":return _cue("letter",bed,-5.25,-17.2,1.14)
		"event","drift":return _cue("letter",bed,-5.55,-14.6,1.06)
		"card","relic","bounty":
			# 首领奖励与后续来信用同一主题。普通战利品提前回到海图曲。
			if d.get("floor",0)==d.get("stations",8)-1:
				return _cue("letter",bed,-6.2,-17.3,1.17)
			return _cue(music,bed,-5.2,-15.9,.93)
	return _cue(music,bed,-4.5,-13.65,1.)
