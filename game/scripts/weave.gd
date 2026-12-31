extends RefCounted
## A card can convert an existing resource into another, extend its lifetime or
## cash it out. All mutations go through fight's normal resolution primitives.
const RULES={
	"feather":"获得#羽", "flock":"耗尽羽，每点追加#点伤害", "wing":"每有1羽，获得#点护盾", "fletch":"花1羽，追斩#次",
	"dives":"每有1羽，下次牌击多#点伤害", "bird":"本战每次集戳获得#羽", "frag":"破绽时追斩#次",
	"alt":"若与上张不同色，获得#羽", "stitch":"花2羽，恢复#点能量", "quill":"花1羽，延长已有破绽#轮",
	"ballast":"装入#舱", "store":"将至多#点护盾存入舱", "launch":"耗尽舱，每舱追加#点伤害",
	"double":"每4舱得#棘", "pump":"至少有4舱时，消耗4舱再获得#点护盾", "drain":"耗尽棘，每点装#舱",
	"boiler":"每3棘装入#舱", "bilge":"本战每次集戳装入#舱", "raft":"每4舱追加#点伤害",
	"return":"每轮开始，消耗至多#舱换等量护盾", "surge":"花6舱，再攻击3次，每次#点伤害",
	"soot":"每点烬造成#点伤害", "wash":"将至多#烬换成等量墨", "cinder":"花3烬抽#张牌",
	"bud":"向梦注入#点", "feed":"消耗至多#烬，每点增加2梦", "lucid":"每6梦获得#点护盾",
	"wake":"满6梦才碎梦，每6梦换#墨", "thaw":"花4烬使墨保留#轮", "pause":"梦龄减#轮",
	"fire":"留#烬", "mirror":"每6梦造成#点穿盾伤害", "fog":"本战每轮开始用1烬换#墨",
	"plan":"将抽牌堆首张零费牌置顶", "fare":"将抽牌堆首张付费牌置顶",
	"coinbag":"获得#筹", "raise":"每有1筹，获得#点护盾", "ante":"耗尽筹，每筹追加#点伤害", "stake":"花2筹，响铃#次",
	"hedge":"下次押错恢复#点能量", "credit":"本战集戳得#筹",
	"pocket":"每剩2张手牌，获得#筹", "worth":"每次连中获得#点护盾", "chain":"每次连中造成#点伤害",
	"deal":"花1筹，抽#张牌", "roll":"将最贵的手牌置顶，获得#铃"
}
const CONDITIONS={
	"stance":"剑式就绪", "winged":"至少有2羽时", "follow":"本轮已追斩时", "swinging":"本轮已换式",
	"loaded":"至少有4舱时", "heavyhold":"至少有8舱时", "emptyhold":"空舱时", "spiked":"至少有3棘时", "anchored":"本轮已合印时",
	"asleep":"有梦种", "spentash":"至少3烬", "mature":"梦龄至少1", "woke":"本轮用梦术后",
	"betok":"本轮押中", "betfail":"本轮押错", "freeplay":"本轮出过零费牌时", "bigrack":"剩余手牌至少4张时", "bellrang":"本轮响铃后"
}

static func setup(s:Dictionary):
	s.merge({"feather":0,"ash":0,"chips":0,"engine":0,"converter":0,"hedge":0,"known_top":""},false)

static func ash(s:Dictionary,value:int):
	if s.hero==2: s.ash=mini(12,s.ash+value)

static func begin(f):
	var s=f.s
	if s.outcome!="" or s.converter<=0:return
	if s.hero==1:
		var taken=mini(s.cargo,s.converter)
		s.cargo-=taken
		f._shield(taken)
	elif s.hero==2 and s.ash>0:
		s.ash-=1
		f._gain(s.converter)

static func combo(f,_major:int):
	var s=f.s
	if s.engine<=0 or s.outcome!="":return
	match s.hero:
		0:s.feather=mini(6,s.feather+s.engine)
		1:s.cargo=mini(24,s.cargo+s.engine)
		3:s.chips=mini(8,s.chips+s.engine)

static func when(s:Dictionary,test:String) -> bool:
	match test:
		"stance":return s.stance>=0
		"swinging":return s.stanced
		"winged":return s.feather>=2
		"follow":return s.flashes>0
		"loaded":return s.cargo>=4
		"heavyhold":return s.cargo>=8
		"emptyhold":return s.cargo==0
		"spiked":return s.resource>=3
		"anchored","woke":return s.art_used
		"asleep":return s.dream>0
		"spentash":return s.ash>=3
		"mature":return s.dream>0 and s.dream_age>=1
		"betok":return s.wager>=0 and s.win_bet
		"betfail":return s.wager>=0 and not s.win_bet
		"freeplay":return s.free>0
		"bigrack":return s.hand.size()>=4
		"bellrang":return s.chimes>0
	return false

static func apply(f,code:String,n:int,suit:int) -> bool:
	var s=f.s
	if s.outcome!="":return true
	match code:
		"feather":s.feather=mini(6,s.feather+n)
		"alt":
			if s.last!=-1 and suit!=s.last: s.feather=mini(6,s.feather+n)
		"flock":
			var value=s.feather
			s.feather=0
			f._strike(value*n)
		"wing":f._print_shield(s.feather*n)
		"dives":s.next+=s.feather*n
		"bird","bilge","credit":s.engine+=n
		"fletch":
			if s.feather>0:
				s.feather-=1
				for i in n:f._flash()
		"stitch":
			if s.feather>=2:
				s.feather-=2
				s.energy+=n
		"quill":
			if s.feather and s.open>0:
				s.feather-=1
				s.open+=n
		"frag":
			if s.open>0:
				for i in n:f._flash()
		"ballast":s.cargo=mini(24,s.cargo+n)
		"store":
			var amount=mini(24-s.cargo,mini(s.block,n))
			s.block-=amount
			s.cargo+=amount
		"launch":
			var value=s.cargo
			s.cargo=0
			f._strike(n*value)
		"double":f._gain(floori(s.cargo/4.0)*n)
		"boiler":s.cargo=mini(24,s.cargo+floori(s.resource/3.0)*n)
		"drain":
			s.cargo=mini(24,s.cargo+s.resource*n)
			s.resource=0
		"pump":
			if s.cargo>=4:
				s.cargo-=4
				f._print_shield(n)
		"raft":f._strike(floori(s.cargo/4.0)*n)
		"surge":
			if s.cargo>=6:
				s.cargo-=6
				f._strike(n,3)
		"return","fog":s.converter+=n
		"soot":f._strike(s.ash*n)
		"fire":ash(s,n)
		"wash":
			var amount=mini(n,s.ash)
			s.ash-=amount
			f._gain(amount)
		"bud":s.dream=mini(36,s.dream+n)
		"cinder":
			if s.ash>=3:
				s.ash-=3
				f._draw(n)
		"feed":
			var amount=mini(floori((36-s.dream)*.5),mini(n,s.ash))
			s.ash-=amount
			s.dream+=amount*2
		"lucid":f._print_shield(floori(s.dream/6.0)*n)
		"mirror":f._strike(floori(s.dream/6.0)*n,1,true)
		"wake":
			var value=floori(s.dream/6.0)
			if value>0:
				s.dream=0
				s.dream_age=0
				f._gain(n*value)
		"thaw":
			if s.ash>=4:
				s.ash-=4
				s.stay+=n
		"pause":s.dream_age=maxi(0,s.dream_age-n)
		"plan","fare":
			for i in range(s.draw.size()-1,-1,-1):
				if (f.book.card(s.draw[i]).cost==0)==(code=="plan"):
					var wanted=s.draw.pop_at(i)
					s.draw.append(wanted)
					s.known_top=wanted if not f._probe or wanted==s.known_top else ""
					break
		"coinbag":s.chips=mini(8,s.chips+n)
		"raise":f._print_shield(s.chips*n)
		"ante":
			var amount=s.chips
			s.chips=0
			f._strike(amount*n)
		"stake":
			if s.chips>=2:
				s.chips-=2
				for i in n:f._bell()
		"hedge":s.hedge+=n
		"pocket":s.chips=mini(8,s.chips+floori(s.hand.size()/2.0)*n)
		"worth":f._print_shield(s.luck*n)
		"chain":f._strike(s.luck*n)
		"deal":
			if s.chips:
				s.chips-=1
				f._draw(n)
		"roll":
			var pos=preload("res://scripts/card_links.gd").heaviest(f.book,s.hand,-1,s.get("sealed",-1),s.get("gratis",[]))
			if pos>=0:
				s.draw.append(f._take(pos))
				s.known_top=s.draw.back()
				f._gain(n)
		_: return false
	return true

static func buffs(s:Dictionary) -> Array:
	var a=[]
	if s.get("feather",0)>0:a.append("风羽 · %d/6，可换盾、追斩或回能。"%s.feather)
	if s.get("ash",0)>0:a.append("梦烬 · %d/12，烧墨留烬，可入梦或换回墨。烧一半墨时，零头进一。"%s.ash)
	if s.get("chips",0)>0:a.append("筹码 · %d/8，可强化盾、换响铃或变成伤害。"%s.chips)
	if s.get("engine",0)>0:a.append("每次邮戳连招，获得%d%s。"%[s.engine,["羽","舱","","筹"][s.hero]])
	if s.get("converter",0)>0:a.append("轮初从舱自动取至多%d盾。"%s.converter if s.hero==1 else "轮初消耗1烬，施%d墨。"%s.converter)
	if s.get("hedge",0)>0:a.append("押错保险 · 下次押错返还%d能。"%s.hedge)
	return a
