extends RefCounted
## A lampfish recognises words, even if the envelope that carried them
## was opened hours ago. No card instance, extra reward or RNG roll is created.
const NAMES=["小舟","小满","小路"]

const REPLY_NAMES=["把星光借它照路","替鲸值一更","替鲸掖好被角","把铃舌裹上棉花"]
const FIRST=["翎羽沾上一点蓝火，风吹不灭。","更次栏里，多了一片小小的蓝鳞。","指腹一碰，纸背洇开一圈水纹。","铃铛里扑通一声，像谁跳进了水。"]
const SIGNED=["把星子排成了一线。","在名字底下按了一枚鳍印。","在落款旁画了个小小的枕头。","拿尾巴敲了两短一长。"]
const KEPT=["航路尽头，留了一颗星给夜归的船。","下半夜，换我。","梦里有一条鱼，替鲸掖了掖被角。","铃舌上，还缠着一小团棉花。"]

static func valid(d:Dictionary,book)->bool:
	var card=d.get("fish_letter","")
	var name=d.get("fish_name",-1)
	var carried=d.get("fish_carried",-1)
	if not card is String or not name is int or not carried is int:return false
	if name not in [-1,0,1,2] or carried not in [-1,0,1,2]:return false
	if not d.light and (not card.is_empty() or name!=-1 or carried!=-1):return false
	return card.is_empty() or (not card.ends_with("+") and book.is_card(card,d.hero) and not book.is_thread_card(card))

static func _familiar(d:Dictionary)->bool:
	return d.get("fish_letter","")=="%d_02"%d.hero

static func _call(d:Dictionary)->String:
	var which=d.get("fish_name",-1)
	return NAMES[which] if which in range(3) else "灯鱼"

static func margin(d:Dictionary,base:String)->String:
	if base.is_empty() or d.get("fish_letter","")!=base:return ""
	if d.get("fish_carried",-1)==1 and _familiar(d):return KEPT[d.hero]
	if d.get("fish_name",-1)>=0:
		return _call(d)+(SIGNED[d.hero] if _familiar(d) else "在信角按了一枚鳍印。")
	return FIRST[d.hero] if _familiar(d) else "信角贴着一片蓝鳞。"

# 蓝鳞落在玩家真有的牌上。优先使用角色的旧物，其次用最近的一张常规牌。
static func keepsake(d:Dictionary,book)->String:
	var familiar="%d_02"%d.hero
	if familiar in d.deck:return familiar
	if familiar+"+" in d.deck:return familiar+"+"
	for n in range(d.deck.size()-1,-1,-1):
		if not book.is_thread_card(d.deck[n]):return d.deck[n]
	return ""

static func scene(d:Dictionary,book,event:int,original:String,options:Array,parcel:String)->String:
	if event==16:
		if parcel.is_empty():return original
		var word=book.card(parcel.trim_suffix("+")).name
		return "咚，咚，咚——邮筒底下，一条灯鱼拿尾巴敲着破碗。碗沿搭着根旧灯绳。你俯下身，它肚里那点豆大的蓝火，倒先照亮了你牌上的「"+word+"」。"
	if event==17:
		var remembered=d.get("fish_letter","")
		if remembered.is_empty():return original
		var preface="灯鱼推来一块浮木，上头拴着巡夜铜牌。翻过来，见习邮差的名帖还空着。"
		if not _familiar(d):
			return preface+"你在纸上写了「"+book.card(remembered).name+"」。才落下末笔，笔尖就让它的灯照蓝了。"
		return preface+[
			"阿翎拿那根翎羽蘸了墨。灯鱼认出那点蓝火，挨着羽尖游了一笔。纸上先有了个竖钩。小……小什么呢？",
			"钟伯刚蘸好墨，它却拿尾巴压住了名帖。钟伯在旁边写了“值夜”两个字。那条尾巴这才肯挪开。",
			"砚璃刚写下“点梦”，灯鱼就把脸贴上去，吐了个泡。泡里也有条小鱼，正等着她起名字。",
			"橘九刚提笔，铃铛响了两声。灯鱼拿尾巴在铜牌上补了长长的一下。橘九笑了。“好耳朵。”"
		][d.hero]
	if event!=18:return original
	var who=_call(d)
	if not _familiar(d):
		return original.replace("灯鱼游到",who+"游到") if who!="灯鱼" else original
	# The same order of offers is preserved. The middle one still heals.
	options[1].label=REPLY_NAMES[d.hero]
	var start=who+"领着一只载信的纸船游到礁下。\n木牌上写着“送到鲸收”。"
	return start+[
		"阿翎一抬头，来路点点蓝光，排成了追星剑的模样。剑尖指着岸。它还替她标了回家的路。",
		"钟伯取下信。背面贴着张十三年前的值夜单。上半夜，梁小满。下半夜，一枚歪歪扭扭的鳍印。墨还没干。",
		"砚璃接过信，纸上全是小小的水纹。她一眼就认出那是“点梦”的起笔。一圈一圈，轻得像在给谁拍背。",
		"信纸里裹着团棉花。橘九刚一抬爪，它便慌忙拿尾巴捂住铜铃。“嘘。底下那位，想歇歇呢。”"
	][d.hero]

static func choose(d:Dictionary,event:int,index:int,parcel:String):
	if event==16 and index in [0,1] and not parcel.is_empty():
		d.fish_letter=parcel.trim_suffix("+")
	elif event==17:d.fish_name=index
	elif event==18:d.fish_carried=index
