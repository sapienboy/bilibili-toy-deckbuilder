extends "res://scripts/fight.gd"
## Only historical test itineraries use the alternate face. Nothing in the
## game references this script. Current runs use Fight directly.
const Prior=preload("res://tests/archived_meter.gd")
const PRICE=2
var _alternate=false

func _init():
	book=preload("res://tests/archived_book.gd").new()

func start(run_data:Dictionary,enemy:int,elite:bool,battle_seed:int):
	super.start(run_data,enemy,elite,battle_seed)
	Prior.start(s,run_data)

func load_data(data:Dictionary)->bool:
	if not super.load_data(data):return false
	s.tide=int(data.get("tide",0))
	s.tide_bursts=int(data.get("tide_bursts",0))
	return Prior.restore(s)

func _pay_postmark(major:int,amount:int,pure:bool,middle:int=-1):
	Prior.marked(self)
	super._pay_postmark(major,amount,pure,middle)

# Published 0.6 action tapes depend on the old immediate stamp payout.
func _bind_mark(major:int,amount:int):
	match major:
		0:_damage(6*amount)
		1:_shield(6*amount)
		2:
			s.energy+=amount
			_draw(amount)
		_:s.cut+=10*amount

func _used()->bool:
	return s.get("_test_turn",-1)==s.turn

func _play(index:int):
	var old=s.tide_bursts
	super._play(index)
	if s.tide_bursts>old:s.log+=" · "+Prior.TITLES[s.hero]

func preview(index:int)->String:
	if not _can_play(index):return super.preview(index)
	var before=s
	s=s.duplicate(true)
	_play(index)
	var text=s.log
	if not s.sides.is_empty():text=Formation.title(before,book,before.target)+" · "+text
	s=before
	return text

func view()->Dictionary:
	var result=super.view()
	result.reply_used=_used()
	result.merge({"tide":s.tide,"tide_bursts":s.tide_bursts,"tide_max":Prior.MAXIMUM,
		"tide_name":Prior.TITLES[s.hero],"tide_text":Prior.EFFECTS[s.hero]})
	return result

func play_legacy(index:int,alternate:bool=true)->bool:
	if alternate and not reply_info(index).get("enabled",false):return false
	_alternate=alternate
	var ok=play(index)
	_alternate=false
	return ok

func reply_info(index:int)->Dictionary:
	if index<0 or index>=s.hand.size() or s.outcome!="":return {}
	var card=book.card(s.hand[index])
	if card.get("art",-1)!=2 or card.get("rank",-1)!=0:return {}
	var why=""
	if _used():why="本轮已回函"
	elif s.hp<=PRICE:why="回函须留1点生命"
	elif s.energy<card.cost:why="能量不足"
	return {"price":PRICE,"enabled":why.is_empty(),"reason":why}

func _apply_card_print(card:Dictionary,color:int,prior:Dictionary):
	if not _alternate:
		super._apply_card_print(card,color,prior)
		return
	s._test_turn=s.turn
	_lose_life(PRICE)
	var plus=int(str(card.id).ends_with("+"))
	match s.hero:
		0:
			s.feather=mini(6,s.feather+1+plus)
			_gain(2)
		1:
			s.cargo=mini(24,s.cargo+4+plus)
			_gain(1)
		2:
			s.ash=mini(12,s.ash+2+plus)
			_gain(3)
		3:
			s.chips=mini(8,s.chips+2+plus)
			_gain(1)
