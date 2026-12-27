extends "res://scripts/cards_terms.gd"
## Reuse the card glossary, with separate hit boxes and relic-specific wording.
const EXTRA={
	"破盾":"让目标的护盾从有变成零。无视护盾直接扣血不算。",
	"护盾":"先抵挡伤害，每点抵挡1点。穿盾伤害会绕过它。",
	"截击":"本轮先于护盾挡伤，每次反弹挡下的一半，零头向上取整。",
	"三色截击":"一组邮戳里刃、潮、星各一枚。获得10点截击，挡伤并反弹一半。",
	"牌击":"打牌直接造成的攻击伤害。邮戳、追斩和信物的额外伤害另算。",
	"下次牌击":"下一次用牌攻击时生效。加伤只加在第一段。",
	"命中":"出牌或战技打中敌人，每段算1次。被护盾挡住也算。",
	"失血":"实际失去生命。伤害被完全挡住就不算。",
	"致命伤":"足以使当前生命降到零的伤害。",
	"无伤":"接下攻击后没有失去生命。用护盾挡住也算。",
	"多段攻击":"一次攻击连续打出多段伤害，每段分别结算。",
	"连击":"敌人的同一招会连续攻击多次。",
	"战技":"每位投递员的专属招式。按 Q 查看，每轮最多用一次。",
	"当前目标":"你正瞄准的敌人或部位。点目标或按 Tab 切换。",
	"主敌":"领头的敌人，不含同伴和部位。",
	"换幕":"守门人进入下一阶段，换一套招式。",
	"邮戳":"每出一张牌盖一枚，集齐三枚按花色结算。没集齐的留到下轮。",
	"余戳":"还没凑齐一组的邮戳。可以留到下一轮。",
	"花色":"刃、潮、星三种。看牌面右上角，改色后按新花色算。",
	"同色":"所比较的牌或邮戳花色相同。",
	"异色":"所比较的牌或邮戳花色不同。",
	"刃牌":"右上角标有「刃」的牌。剑式改色后按新花色算。",
	"潮牌":"右上角标有「潮」的牌。剑式改色后按新花色算。",
	"星牌":"右上角标有「星」的牌。剑式改色后按新花色算。",
	"寄信":"花1点能量寄牌，得3点护盾。下战起手收牌，首轮多1点能量。",
	"回执":"寄出的牌在途中被移除了。下战收不到牌，首轮仍多1点能量。",
	"收回":"打出后暂存，下轮抽牌前拿回手里。",
	"本战移除":"这场战斗不能再抽到，下一场仍在牌组里。",
	"回鞘":"花1锋把下一张牌改为潮，打出时获得4点护盾。",
	"引星":"花1锋把下一张牌改为星，打出时多抽1张牌。",
	"急救":"消耗舱量，回复生命并获得护盾。每场战斗最多两次。",
	"回梦":"结束梦境，将梦值换成墨和护盾。",
	"起手":"这里指本轮打出的第一张牌。",
	"能量":"打牌支付的费用。每轮通常有3点，用不完的不会自动保留。",
	"牌费":"打出这张牌需要的能量，标在左上角。",
	"邮贝":"航程中使用的钱，可以买牌、买信物或支付服务费用。",
	"弃牌":"打出或丢弃的牌通常进入弃牌堆。抽牌堆用完后会重新洗入。",
	"手牌上限":"手中最多有10张牌，手满时不能再抽。",
	"手牌":"当前拿在手里的牌，不含正在打出的牌。上限10张。",
	"生命":"回复时不能超过生命上限。失去的生命不会在战后自动回满。",
	"轮末":"结束本轮，进入下一轮之前。",
	"首轮":"战斗或指定阶段的第一轮。",
	"首张牌":"这轮打出的第一张牌。使用战技不算出牌。"
}
const NAMES={
	"击破敌盾":"破盾","击破敌人护盾":"破盾","敌盾":"护盾",
	"失过血":"失血","每段牌击":"牌击","刃牌":"刃牌","潮牌":"潮牌","星牌":"星牌",
	"刃邮":"刃戳","潮邮":"潮戳","星邮":"星戳","三色截击":"三色截击",
	"三种花色":"花色","三色":"花色","不同色":"异色","集过戳":"集戳",
	"非零费牌":"付费牌","非零费":"付费牌","费用":"牌费","余能":"能量",
	"寄出手牌":"寄信","寄过牌":"寄信","寄牌":"寄信","寄出的牌":"寄信","移除一张牌":"本战移除",
	"船舱":"舱","棘甲":"棘","梦值":"梦","轮末生效":"留到轮末"
}
var _cursor=0
var _source=""

func _init():
	super(EXTRA,NAMES)

# Let Canvas fit and render the original paragraph. Each line uses the same
# glyph metrics for the tinted text and the mouse region, even at native DPI.
func effect(p,area:Rect2,copy:String,size:int,color:Color,align:int=0,dark:bool=false):
	if p._help_layer:
		p.wrap(area,copy,size,color,align)
		return
	var previous=p.ink_run
	_cursor=0
	_source=copy
	p.ink_run=_line.bind(area,scan(copy),GOLD if dark else INK)
	p.wrap(area,copy,size,color,align)
	p.ink_run=previous

func _line(p,face,at,line,px,color,area,marks,accent):
	var start=_source.find(line,_cursor)
	if start<0:start=_cursor
	record(p,face,at,line,px,color,marks,start,"relic",area,accent)
	_cursor=start+line.length()

# A few gifts carry six or seven conditions. Use tighter row padding on
# that page only, retaining the same font and all definitions.
func _heights(p,keys:Array,width:float)->Array:
	if keys.size()<5:return super._heights(p,keys,width)
	var result=[]
	var body=width-49.-_label_width(p,keys)
	for key in keys:
		var lines=p.lines_for(TERMS[key],body,22).size()
		result.append(maxf(40.,lines*29.+5.))
	return result

func explain(p,area:Rect2,copy:String,column:Rect2):
	var keys=[]
	for span in scan(copy):
		if span[2] not in keys:keys.append(span[2])
	var focus=pointed(p,"relic",area)
	if focus!="":keys=[focus]
	sheet(p,keys,column)

func hover_note(p):
	if p._touch_mode or p.lifting or p.modal=="relic_detail" or not last_terms.is_empty():return
	for mark in _rows:
		var r=mark[1]
		if not r.has_point(p.mouse) or not mark[2].has_point(p.mouse-r.position):continue
		var keys=[mark[3]]
		var width=clampf(p._width(TERMS[keys[0]],22)+_label_width(p,keys)+75.,490.,minf(840.,p.w-36))
		var height=_heights(p,keys,width)[0]+18.
		var left=clampf(r.get_center().x-width*.5,18.,p.w-width-18.)
		var top=r.position.y-height-10
		if r.position.y<310. and r.end.x+width+50.<p.w and p.modal=="" and p.screen=="run":
			left=r.end.x+30.
			top=r.get_center().y-height*.5
		elif top<78.:top=r.end.y+10
		sheet(p,keys,Rect2(left,top,width,height))
		return
