extends "res://scripts/fight.gd"
## Test-only observers. Counters live outside s and are enabled only around
## accepted actions, never while a player is inspecting the current hand.
## Source buckets include downstream triggers. The card and source views
## overlap and must not be added to one another.
const TRACK=["future","extra","slow","delay"]
const COSTS={"steam":"cargo","pump":"cargo","surge":"cargo","launch":"cargo","tines":"cargo","lotus":"ash",
	"plume_heal":"feather","plume_guard":"feather","plume_draw":"feather","plume_gap":"feather",
	"fletch":"feather","stitch":"feather","flock":"feather","feed":"ash","kindle":"ash",
	"cinder":"ash","wash":"ash","bank_chip":"chips","cover_chip":"chips","stake":"chips","deal":"chips"}
var totals={}
var sources={}
var cards={}
var conditions={}
var effects={}
var turns=[]
var _row={}
var _card={}
var _live=false
var _opening=false
var _dealing=false
var _finish=false
var _before={}
var _closing={}
var _cost=0
var _returns=[]
var _held=[]
var _auto_seen=0

func _bucket(table:Dictionary,key:String)->Dictionary:
	if not table.has(key):table[key]={}
	return table[key]

func _plus(table:Dictionary,key:String,n:int=1):
	if n!=0:table[key]=table.get(key,0)+n

func _count(key:String,n:int=1):
	_plus(totals,key,n)
	_plus(_row,key,n)
	if not _card.is_empty():_plus(_card,key,n)

func _queued()->Dictionary:
	var result={}
	for key in TRACK:result[key]=s.get(key,0)
	result.returning=s.get("returning",[]).size()
	return result

func _pass_hand():
	_returns=s.returning.duplicate()
	super._pass_hand()

func start(run_data:Dictionary,enemy:int,elite:bool,battle_seed:int):
	_live=true
	_row=_bucket(sources,"opening")
	super.start(run_data,enemy,elite,battle_seed)
	_live=false

func _begin():
	if not _live:
		super._begin()
		return
	var previous=_row
	_row=_bucket(sources,"opening")
	_opening=true
	_dealing=true
	_auto_seen=0
	var turn={"turn":s.turn+1,"due":_queued()}
	turn.due.returning=_returns.size()
	if s.turn>0:
		for key in TRACK:_count("due_"+key,turn.due[key])
	turns.append(turn)
	super._begin()
	turn.merge({"open_hand":s.hand.size(),"open_energy":s.energy})
	_count("turns")
	# Open hand is the number of occupied slots. A damp letter is
	# neither a card received nor a paid return.
	_count("opening_cards",s.hand.size()-s.hand.count("wet"))
	_count("opening_energy",s.energy)
	_opening=false
	_returns=[]
	_dealing=false
	_row=previous

func _draw(count:int):
	if not _live:
		super._draw(count)
		return
	# Returned cards enter the hand BEFORE the normal deal; do not count
	# them as additional draws or let ordinary copies inflate the result.
	var base=5+int(15 in s.relics)-s.hand.count("wet")
	var deal=_opening and _dealing and count==base+s.extra
	if deal:
		_dealing=false
		if "wet" in s.hand:
			_count("wet_slots")
			turns.back().wet=true
		var already=s.hand.duplicate()
		for id in _returns:
			if id in already:
				already.erase(id)
				_count("returned")
				_plus(_bucket(cards,id),"returned")
			else:_count("return_to_deck")
	var size=s.hand.size()
	super._draw(count)
	var received=s.hand.size()-size
	var requested=maxi(0,count)
	_count("draw_requested",requested)
	_count("drawn",received)
	if received<requested:
		var reason="draw_full" if s.hand.size()>=Book.HAND_LIMIT else ("draw_short" if s.outcome=="" else "draw_ended")
		_count(reason,requested-received)
	if deal:
		var extra=clampi(received-base,0,maxi(0,s.extra))
		turns.back().extra_drawn=extra
		_count("extra_drawn",extra)

func _when(test:String)->bool:
	var pass_gate=super._when(test)
	if _live and not test.is_empty() and test!="left":
		var gate=_bucket(conditions,test)
		_plus(gate,"checked")
		if pass_gate:_plus(gate,"passed")
	return pass_gate

func _effect(code:String,n:int,suit:int):
	if not _live:
		super._effect(code,n,suit)
		return
	var fx=_bucket(effects,code)
	_plus(fx,"calls")
	_plus(fx,"printed",n)
	# For left.X, count resolution at the point of execution, not when
	# selecting a card to hold. A victory or defeat can skip this window.
	if _finish and not _opening:
		for i in _held.size():
			var match_fx=_held[i]
			if match_fx[3] or match_fx[1]!=code or match_fx[2]!=n:continue
			_plus(_bucket(cards,match_fx[0]),"left_fired")
			_count("left_fired")
			_held.remove_at(i)
			break
	var energy=s.energy
	var queued=_queued()
	var hand_size=s.hand.size()
	var token=COSTS.get(code,"")
	var held=s.get(token,0)
	var ripe=s.dream
	var stock=s.cargo
	var spent=s.spent.size()
	var exchange=code=="swap" and not s.draw.is_empty() and Links.heaviest(book,s.hand,-1,s.get("sealed",-1))>=0
	super._effect(code,n,suit)
	match code:
		"borrow":_count("blade_returned" if s.spent.size()<spent else "blade_fallback")
		"stow":
			_count("stowed" if s.spent.size()>spent else "empty_hold")
			_plus(fx,"cargo_gained",s.cargo-stock)
		"ripen":_count("ink_applied" if ripe==0 else ("dream_burst" if s.dream==0 else "dream_grew"))
		"swap":_count("top_swapped" if exchange else "no_exchange")
	if token!="":
		var cost=held-s[token]
		if cost>0:
			_plus(fx,"used")
			_plus(fx,"spent_"+token,cost)
			_count("paid_"+code)
		else:_plus(fx,"no_payment")
	_plus(fx,"net_energy",s.energy-energy)
	_plus(fx,"net_hand",s.hand.size()-hand_size)
	var after=_queued()
	for name in queued:
		_plus(fx,"net_"+name,after[name]-queued[name])

func _bell():
	var bells=s.chimes
	super._bell()
	if _live and s.chimes>bells:
		_count("rings",s.chimes-bells)
		_count("automatic_rings" if s.bells>_auto_seen else "direct_rings")
		_auto_seen=s.bells

func _shield(n:int):
	var before=s.block
	super._shield(n)
	if _live:_count("shield_added",maxi(0,s.block-before))

func begin_action(w:Dictionary,kind:String,id:String=""):
	_finish=kind=="end"
	_live=true
	_held.clear()
	_row=_bucket(sources,kind)
	_card={}
	_cost=0
	if kind=="card":
		var c=book.card(id)
		_card=_bucket(cards,id)
		_plus(_card,"plays")
		_cost=c.cost
		_count("cards_played")
		if _cost==0:_count("zero_cost")
		for fx in c.fx:
			if fx[2]=="left":_count("left_played")
	elif kind=="mail":
		_cost=1
		_count("mailed")
		if not id.is_empty():_plus(_bucket(cards,id),"mailed")
	elif _finish:
		for slot in w.hand.size():
			var kept=w.hand[slot]
			# Same text is often shared by different prints. A locked or
			# burned copy cannot claim a different card's end-turn effect.
			var blocked=slot==w.get("sealed",-1) or (slot==w.get("kindled",-1) and w.get("threat",{}).get("pending",false))
			for fx in book.card(kept).fx:
				if fx[2]!="left":continue
				_held.append([kept,fx[0],fx[1],blocked])
				_plus(_bucket(cards,kept),"left_held")
				_count("left_held")
		_closing=turns.back()
		if not w.get("threat",{}).is_empty():_closing.threat=w.threat.duplicate()
		# These are observations of a committed end-turn action, never inputs
		# to the pilot. Keep the live warning separate from actual HP lost.
		_closing.merge({"end_energy":w.energy,"end_hand":w.hand.size(),"played":w.played,
			"hp":w.hp,"foe_hp":w.foe_hp,"intent":w.intent,"phase":w.phase,"pattern":w.pattern,
			"hits":w.hits,"per_hit":w.per_hit,"shield":w.block,"cut":w.cut,"scales":w.scales,
			"colors":s.played_colors.duplicate(),"stars":w.stars,"sets":s.combos,
			"stamps":w.stamps,"exposure":Trial.exposure(s),"elite_force":Foes.elite_force(s),
			"triggers":s.extra_turn.duplicate(),"once":s.extra_once.duplicate()})
		_count("unspent",w.energy)
	_before=_queued()
	_before.energy=w.energy
	_before.triggers=w.combo_count
	_before.mixed=s.total_3colors

func finish_action():
	if _finish:
		_count("left_skipped",_held.size())
		_closing["loss"]=s.last_attack.get("loss",0)
		_closing["pierced"]=s.last_attack.get("pierced",0)
		_closing["ink"]=s.last_attack.get("ink",0)
		_closing["reflected"]=s.last_attack.get("reflected",0)
		_closing["cancelled"]=s.last_attack.get("ink_kill",false)
		if s.last_attack.has("hazard"):
			_closing.hazard=s.last_attack.hazard.duplicate()
			if _closing.hazard.landed:_count("landed_"+_closing.hazard.kind)
		_closing={}
	else:
		_count("energy_paid",_cost)
		_count("energy_back",s.energy-_before.energy+_cost)
		_count("sets",s.triggers-_before.triggers)
		_count("mixed_sets",s.total_3colors-_before.mixed)
		var now=_queued()
		for key in now:_count("net_"+key,now[key]-_before[key])
		if now.future>_before.future:_count("promised_energy",now.future-_before.future)
		if now.returning>_before.returning:
			var returns=_bucket(effects,"returnhand")
			_plus(returns,"calls",now.returning-_before.returning)
	_live=false
	_card={}
	_held.clear()

func report()->Dictionary:
	return {"totals":totals,"sources":sources,"cards":cards,"effects":effects,
		"conditions":conditions,"turns":turns,"unclaimed":_queued()}
