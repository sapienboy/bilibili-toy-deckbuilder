extends RefCounted
## A continuous card has two distinct parts: the one-time action and the
## modifiers installed for the rest of the encounter.
const PowerSet=preload("res://scripts/power_set.gd")
const DURING={
	"speed":"每次追斩多造成%d点伤害",
	"case":"每次追斩多得%d点护盾",
	"inkling":"每次追斩抽%d张牌",
	"bird":"每次集戳得%d羽",
	"plate":"每次打出潮牌多得%d盾",
	"rust":"每轮开始得%d棘",
	"dock":"每段受击后得%d盾",
	"return":"每轮开始，消耗至多%d舱换等量护盾",
	"bilge":"每次集戳装%d舱",
	"mist":"每轮开始获得%d墨",
	"drip":"每出1张刃牌获得%d墨",
	"fog":"轮初有烬时，消耗1烬施%d墨",
	"chime":"每次响铃造成%d点伤害",
	"den":"每次响铃得%d盾",
	"zero":"每出1张零费牌，造成%d点伤害",
	"credit":"每次集戳得%d筹"
}
static func continuous(fx:Array)->Dictionary:
	var grants={}
	for op in fx:
		if DURING.has(op[0]) or PowerSet.TERMS.has(op[0]):
			grants[op[0]]=grants.get(op[0],0)+op[1]
	return grants

static func text(grants:Dictionary)->String:
	var lines=PackedStringArray()
	for code in grants:
		var format=DURING[code] if DURING.has(code) else PowerSet.TERMS[code]
		lines.append(format%grants[code])
	return "。".join(lines)+("。" if not lines.is_empty() else "")

static func active(book,s:Dictionary)->Array:
	var slots={}
	for id in s.gone:
		var card=book.card(id)
		if card.kind!="power":continue
		var base=id.trim_suffix("+")
		if not slots.has(base):
			slots[base]={"id":id,"name":book.card(base).name,"stacks":0,"values":{},"upgraded":0}
		var entry=slots[base]
		entry.stacks+=1
		entry.upgraded+=int(id.ends_with("+"))
		for stat in card.grants:
			entry.values[stat]=entry.values.get(stat,0)+card.grants[stat]
	var out=slots.values()
	for entry in out:entry.text=text(entry.values)
	return out
