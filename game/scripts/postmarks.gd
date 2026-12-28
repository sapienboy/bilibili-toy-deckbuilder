extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## 三色在集齐时结算。仅同色加成和旧存档已有的待揭戳会带到下张牌。
## 未揭的戳留在桌上，不属于手牌、能量或本轮截击值。
const BLADE=0
const TIDE=1
const STAR=2
const THREE=3
const NAME=["刃邮","潮邮","星邮","三色"]
const INK=["#ffa188","#78e7e3","#d5bcff","#ffd783"]
const GUIDE=[
	"下张牌的第一次牌击多造成%d点伤害。",
	"下张牌首次获得护盾时，额外获得%d点护盾。",
	"打出下一张牌后抽%d张。",
	"打出下一张牌后恢复%d点能量。"]
const AMOUNT=[4,4,1,1]
const HOW="每打出一张牌就盖一枚同色戳。邮戳能留到下轮。刃、潮、星各一枚，立即发动角色的合印。"
const COLORS="两枚同色就增强下一张牌，三枚同色效果翻倍。下一张没用上，加成就消失。"

static func valid(s:Dictionary)->bool:
	if s.has("mirror_group") and (not s.mirror_group is int or 3 not in s.relics or 3 not in s.used or s.mirror_group<1 or s.mirror_group>s.triggers):return false
	if not s.has("postmark"):return true
	var mark=s.postmark
	if not mark is Array or mark.size()!=2:return false
	if not mark[0] is int or mark[0] not in range(4) or not mark[1] is int:return false
	var factor=Tune.relic(3,2) if 3 in s.relics and 3 in s.used and s.get("mirror_group",1)==s.triggers else 1
	return s.triggers>0 and (mark[1]==factor or (mark[0]!=THREE and mark[1]==2*factor))

static func value(mark:Array)->int:
	return AMOUNT[mark[0]]*mark[1]

static func label(mark:Array)->String:
	if mark.is_empty():return ""
	return ["首击+%d","得盾+%d","抽%d张","回%d能"][mark[0]]%value(mark)

static func explain(mark:Array)->String:
	if mark.is_empty():return HOW
	return NAME[mark[0]]+" · "+GUIDE[mark[0]]%value(mark)+"可留到下轮。"
