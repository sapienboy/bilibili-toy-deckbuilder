extends RefCounted
## A listening folio opened from a keeper's portrait. The two cues and
## painted scene are the actual ones used in combat. No campaign state.
const Book=preload("res://scripts/menagerie.gd")
const Soundstage=preload("res://scripts/soundstage.gd")
const Theater=preload("res://scripts/stagecraft.gd")
const KEEPER=preload("res://scripts/foundation.gd").KEEPER_ORDER
const NOTES={
	11:"钟下旧时有家粥铺。头一声淘米，二声添柴，三声响，潮便退了。",
	100:"沉了三百年的金子，敲起来竟是铜钱落在瓷碗里的声音。",
	101:"它守着一封写给海的信。封泥上有一枚很小的乳牙印。",
	12:"翻过折帆岭，风就有了骨头。山下的人捡回来，削成笛子。",
	102:"日头落山时，它总往西飞一程。说是旧年有人托它等等。",
	103:"过冬前，鸢后从云上裁下一匹布。岭下孩子一人一件棉衣。",
	13:"台下早空了。那两副面具还在争，今夜究竟该谁先谢幕。",
	104:"暮鼓一响，唱生的换了旦腔。隔着帘子，她们替彼此哭。",
	105:"绣娘一生只漏了一针。月色就从那一针里淌了一千年。",
	14:"每到子时，它就把钟摆轻轻捉住，好让赶夜路的人多睡一刻。",
	106:"最后一粒沙落下去，钟庭的树又开了一树白花。",
	107:"判官只肯审昨日的案子。问他明日如何，他把秤盘一翻。",
	15:"撑船人听得出，哪一声是它在叫孩子，哪一声是岸上的人。",
	108:"沉船的桅顶还系着红布条。一遇西风，海底便有船队出发。",
	109:"它背上有一间灯火通明的客栈。每张枕下都压着一枚星子。",
	16:"有人在龙门前求了一场雨。后来下了十三年，始终没落地。",
	110:"链上结了霜，敲一敲，听得见里头有条开春的小河。",
	111:"龙皇每夜巡视千灯，只替那些窗前还留着饭菜的人家添油。"
}
const NIGHT=Color("081421")
const GOLD=Color("f4cc86")
const WHITE=Color("fff3d9")
const BLUE=Color("b9ced9")
var keeper=11
var side=0
var changed=0.
var voiced=-5.
var stage=Theater.new()

func pick(id:int,now:float):
	if id not in KEEPER:return
	keeper=id
	side=0
	changed=now
	voiced=-5.

func next(step:int,now:float):
	pick(KEEPER[posmod(KEEPER.find(keeper)+step,KEEPER.size())],now)

func switch_to(index:int,now:float):
	if index in [0,1] and side!=index:
		side=index
		changed=now

func call_voice(p):
	if p.t-voiced<.52:return
	if p.muted or p.loudness==0 or p.fx_level==0:
		p.note("音效已关闭")
		return
	voiced=p.t
	var sample=p.score.call_sign(keeper)
	if sample=="":sample=p.score.GUARDIANS[keeper]
	p.sound(sample,-5.4+p.score.TRIM.get(sample,0.),p.score.RETURNS[keeper] if side==1 else 1.,.12)

func _link(p,rect:Rect2,label:String,action:String,arg:int=-1,active:bool=false):
	var focus=p.hover(rect) or active
	var fill=GOLD if active else (Color("254055ed") if focus else Color("0c2032ed"))
	p.box(rect,fill,GOLD if focus else Color("af9573b0"),7,1.8)
	p.txt(rect.grow(-6),label,30 if p.portrait else 26,NIGHT if active else WHITE,1,true)
	p.hit(rect,action,arg)

func _record(p,pt:Vector2,r:float,tone:Color,spinning:bool):
	var t=p.t*.43 if spinning and p._motion else 0.
	p.dot(pt,r,Color("0b1724"))
	for j in 8:
		p.draw_arc(pt,r*(.40+j*.079),0.,TAU,78,Color(tone,.22 if j!=7 else .85),1.3,true)
	for k in 2:
		var a=t+k*PI
		for j in range(4,8):
			p.draw_arc(pt,r*(.40+j*.079),a,a+.52,14,Color(GOLD,.56),2,true)
	p.dot(pt,r*.42,Color("a53827"))
	p.draw_arc(pt,r*.35,.0,TAU,36,GOLD,1.3,true)
	p.dot(pt,r*.078,GOLD)
	p.dot(pt+Vector2.from_angle(t)*r*.253,r*.046,WHITE)

func paint(p):
	var tall=p.portrait
	var sea=Book.base(keeper)-11
	var tint=Color(Theater.FIGURES[keeper][1]).lerp(GOLD,.35)
	var moment=p.t if p._motion else 0.
	var s={"enemy":keeper,"base_enemy":sea+11,"phase":side+1,"phase_warning":false}
	var area=Rect2(0,0,p.w,950 if tall else p.h)
	p.draw_rect(Rect2(0,0,p.w,p.h),NIGHT)
	stage.backdrop(p,area,s,sea)
	p.shade(Rect2(0,0,p.w,222),Color(NIGHT,.89),Color(NIGHT,0))
	if tall:
		p.shade(Rect2(0,585,p.w,365),Color(NIGHT,0),NIGHT)
	else:
		p.shade(Rect2(0,0,1080,p.h),Color(NIGHT,.99),Color(NIGHT,0.),true)
		p.shade(Rect2(0,540,p.w,360),Color(NIGHT,.0),Color(NIGHT,.95))
		p.shade(Rect2(0,0,920,p.h),Color(NIGHT,.57),Color(NIGHT,0.),true)
	var a=Rect2(105,125,690,690) if tall else Rect2(785,81,704,704)
	var note=clampf(1.-(p.t-voiced)/1.7,0.,1.) if p._motion else 0.
	stage.second_crown(p,a,s)
	stage.actor(p,a,s,note)
	if p._motion and p.t-changed<.42:
		p.draw_rect(Rect2(0,0,p.w,p.h),Color(NIGHT,.58*(1.-(p.t-changed)/.42)))
	var n=KEEPER.find(keeper)+1
	p.txt(Rect2(56,43,465,50),"听潮室    /    "+Theater.SEA_NAMES[sea]+"       %02d  ·  18"%n,28 if tall else 24,GOLD,0)
	_link(p,Rect2(p.w-187,34,135,65),"收起","back")
	var x=80. if tall else 91.
	var top=816. if tall else 188.
	var width=740. if tall else 570.
	p.brush(Rect2(x,top,width,118),p.book.enemy(keeper).name,94 if tall else 93,WHITE,0)
	p.line(Vector2(x,top+138),Vector2(x+width,top+138),Color(GOLD,.64),1.6)
	p.diamond(Vector2(x+width,top+138),6.,GOLD)
	p.wrap(Rect2(x,top+157,width,112),NOTES[keeper],32 if tall else 29,WHITE,0)
	var y=top+319.
	var audible=p._activated and not p.muted and p.music_level>0 and p.loudness>0
	var playing=audible and p._music.playing
	_record(p,Vector2(x+52,y+28),55,tint,playing)
	p.txt(Rect2(x+134,y-27,width-156,39),"乐声已关" if not audible else ("初相" if side==0 else "觉醒"),23,BLUE,0)
	p.brush(Rect2(x+129,y+10,width-110,72),Soundstage.title(keeper),48 if tall else 44,GOLD,0)
	var keys=top+438.
	var step=(width+14.)/3.
	for j in 3:
		_link(p,Rect2(x+step*j,keys,step-14.,82 if tall else 65),["听初相","听觉醒","听鸣声"][j],"album_phase" if j<2 else "album_call",j,j==side)
	if tall:
		_link(p,Rect2(x,1412,345,88),"上一位","album_step",-1)
		_link(p,Rect2(475,1412,345,88),"下一位","album_step",1)
	else:
		_link(p,Rect2(91,772,185,65),"上一位","album_step",-1)
		_link(p,Rect2(302,772,185,65),"下一位","album_step",1)
