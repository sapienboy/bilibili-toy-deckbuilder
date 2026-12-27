extends "res://scripts/fight.gd"
## Only the live stage asks for the individual, resolved contacts of one
## action. Nothing is added to s, view(), the RNG, saves or previews.
const MAX_CONTACTS=48
var _rolling=false
var _ending=false
var _striker=-1
var _number=0
var _contacts=[]

func start_contacts(ending:bool):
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

func _injury(n:int,piercing:bool=false,through:int=0):
	if not _rolling or _striker<0 or _contacts.size()>=MAX_CONTACTS:
		super._injury(n,piercing,through)
		return
	var before=Vector2i(s.hp,s.block)
	super._injury(n,piercing,through)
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
		_contacts.append({"slot":i,"hit":_contacts.size(),"delta":delta})
