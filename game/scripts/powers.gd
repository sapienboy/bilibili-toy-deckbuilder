extends RefCounted
## A continuous card has two distinct parts: the one-time action and the
## modifiers installed for the rest of the encounter.
const PowerSet=preload("res://scripts/power_set.gd")
const DURING={
	"speed":"本战每次追斩，多造成%d点伤害",
	"case":"本战每次追斩，获得%d点护盾",
	"inkling":"本战每次追斩，抽%d张牌",
	"bird":"本战每次集戳，获得%d羽",
	"plate":"本战每打出1张潮牌，获得%d点护盾",
	"rust":"本战每轮开始时，获得%d棘",
	"dock":"本战每段受击后，获得%d点护盾",
	"return":"每轮开始时，消耗至多%d舱，获得等量护盾",
	"bilge":"本战每次集戳，装入%d舱",
	"mist":"本战每轮开始时，获得%d墨",
	"drip":"本战每打出1张刃牌，获得%d墨",
	"fog":"每轮开始时若有烬，消耗1烬，获得%d墨",
	"chime":"本战每次响铃，造成%d点伤害",
	"den":"本战每次响铃，获得%d点护盾",
	"zero":"本战每打出1张零费牌，造成%d点伤害",
	"credit":"本战每次集戳，获得%d筹"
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
