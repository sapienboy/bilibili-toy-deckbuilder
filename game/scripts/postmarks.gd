extends RefCounted
## 「集戳」在第三戳当下完成。最先打出的下一张牌才揭走邮戳。
## 未揭的戳留在桌上，不属于手牌、能量或本轮截击值。
const BLADE=0
const TIDE=1
const STAR=2
const THREE=3
const NAME=["刃邮","潮邮","星邮","三色截击"]
const INK=["#ffa188","#78e7e3","#d5bcff","#ffd783"]
const GUIDE=[
	"下张牌的第一次牌击多造成%d点伤害。",
	"下张牌首次获得护盾时，额外获得%d点护盾。",
	"下张牌若花费能量，打出后抽%d张牌。",
	"下张牌每花1点能量，获得%d点截击。最多算2点能量。"]
const AMOUNT=[4,4,1,3]
const HOW="每出一张牌盖一枚戳。三枚集齐，给下一张打出的牌加效果。可以留到下轮。下一张没用上，效果就消失。"
const COLORS="两枚同色看这两枚，三枚同色效果翻倍。三色各一枚则是截击。"

static func valid(s:Dictionary)->bool:
	if not s.has("postmark"):return true
	var mark=s.postmark
	if not mark is Array or mark.size()!=2:return false
	if not mark[0] is int or mark[0] not in range(4) or not mark[1] is int:return false
	var factor=2 if 3 in s.relics and 3 in s.used and s.triggers==1 else 1
	return s.triggers>0 and (mark[1]==factor or (mark[0]!=THREE and mark[1]==2*factor))

static func value(mark:Array)->int:
	return AMOUNT[mark[0]]*mark[1]

static func label(mark:Array)->String:
	if mark.is_empty():return ""
	return ["首击+%d","得盾+%d","付费抽%d","每费截%d"][mark[0]]%value(mark)

static func explain(mark:Array)->String:
	if mark.is_empty():return HOW
	return NAME[mark[0]]+" · "+GUIDE[mark[0]]%value(mark)+"可跨轮。没用上也会消失。"

static func cut(mark:Array,cost:int)->int:
	return mini(2,cost)*value(mark)
