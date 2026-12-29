extends "res://scripts/fight.gd"
## Only the live stage asks for the individual, resolved contacts of one
## action. Nothing is added to s, view(), the RNG, saves or previews.
const MAX_CONTACTS=48
var _rolling=false
var _ending=false
var _striker=-1
var _number=0
var _contacts=[]
var seal_cue={}

# 结算时记下真正合拢的三枚戳和受益的那一张牌。演出不重新抽牌或猜测目标。
func _stamp(suit:int):
	if not _rolling or _probe or s.outcome!="" or s.stamps.size()!=2 or s.stamps[0]==s.stamps[1] or suit in s.stamps:
		super._stamp(suit)
		return
	var start=_contacts.size()
	var guard=s.block
	var before=s.hand.size()
	seal_cue={"colors":s.stamps+[suit],"slot":_seal_note.get("index",-1),"target":-1}
	super._stamp(suit)
	if s.hero==3 and s.hand.size()>before:seal_cue.slot=before
	seal_cue.guard=s.block-guard
	for i in range(start,_contacts.size()):
		_contacts[i].seal=true
		if i==start:seal_cue.target=_contacts[i].slot


func start_contacts(ending:bool):
	seal_cue={}
	_contacts=[]
	_rolling=true
	_ending=ending
	_striker=-1
	_number=0

func take_contacts()->Array:
	var found=_contacts
	_contacts=[]
	_rolling=false
	_ending=false
	_striker=-1
	_number=0
	return found

func _receive_hits(dmg:int,hits:int,index:int)->Dictionary:
	if not _rolling:return super._receive_hits(dmg,hits,index)
	_striker=index
	_number=0
	var report=super._receive_hits(dmg,hits,index)
	_striker=-1
	return report

func _injury(n:int):
	if not _rolling or _striker<0 or _contacts.size()>=MAX_CONTACTS:
		super._injury(n)
		return
	var before=Vector2i(s.hp,s.block)
	super._injury(n)
	_contacts.append({"slot":-1,"source":_striker,"hit":_number,"delta":Vector2i(s.hp,s.block)-before})
	_number+=1

func _damage(n:int,piercing:bool=false,against:int=-1):
	if not _rolling or _ending or n<=0 or s.outcome!="" or _contacts.size()>=MAX_CONTACTS:
		super._damage(n,piercing,against)
		return
	var i=s.target if against<0 else against
	var before=Vector2i(Formation.hp(s,i),Formation.armor(s,i))
	super._damage(n,piercing,against)
	var delta=Vector2i(Formation.hp(s,i),Formation.armor(s,i))-before
	if delta!=Vector2i.ZERO:
		_contacts.append({"slot":i,"hit":_contacts.size(),"delta":delta,
			"cracked":delta.y<0 and before.y+delta.y==0,"through":piercing})
