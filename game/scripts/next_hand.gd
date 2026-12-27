extends RefCounted
## Report only the cards the courier can see. No enemy simulation, no peeking
## into the deck. These are conditional promises if play stops right now.
const LABELS={"future":"加%d能","fresh":"多抽%d张","slow":"得%d盾","wait":"穿盾%d伤"}

static func pending(book,hand:Array)->Array:
	var items=[]
	for id in hand:
		var card=book.card(id)
		for fx in card.fx:
			if fx[2]=="left":items.append([id,fx[0],fx[1]])
	return items

static func _titles(book,ids:Array)->String:
	var counts={}
	for id in ids:counts[id]=int(counts.get(id,0))+1
	var out=PackedStringArray()
	for id in counts:
		out.append("「"+book.card(id).name+"」"+("×%d"%counts[id] if counts[id]>1 else ""))
	return "、".join(out)

static func detail(book,items:Array,returning:Array)->Array:
	var rows=[]
	if not returning.is_empty():
		var allowed=mini(book.HAND_LIMIT,returning.size())
		var first=_titles(book,returning.slice(0,allowed))
		rows.append("下轮收回 · "+first+"。先收回，再抽牌。")
		if returning.size()>allowed:rows.append("手牌放不下的，从抽牌堆顶接着拿。")
	var counts={}
	for item in items:
		if not counts.has(item[0]):counts[item[0]]=[item[1],item[2],0]
		counts[item[0]][2]+=1
	for id in counts:
		var data=counts[id]
		var name=book.card(id).name+("×%d"%data[2] if data[2]>1 else "")
		rows.append("留到轮末 · "+name+"，下轮"+LABELS[data[0]]%(data[1]*data[2])+"。")
	return rows

static func hint(book,s:Dictionary)->String:
	var left=s.get("waiting",[])
	var back=s.get("returning",[])
	if left.is_empty() and back.is_empty():return ""
	var totals={}
	for row in left:totals[row[1]]=int(totals.get(row[1],0))+row[2]
	var out=PackedStringArray()
	for code in LABELS:
		if totals.has(code):out.append(LABELS[code]%totals[code])
	if not back.is_empty():
		out.append("收回"+(_titles(book,back) if back.size()==1 else "%d张牌"%mini(back.size(),book.HAND_LIMIT)))
	var title="下轮"
	if not left.is_empty():
		title=("留下「"+book.card(left[0][0]).name+"」" if left.size()==1 else "留下%d张牌"%left.size())+"，下轮"
	return title+"、".join(out)+"。"
