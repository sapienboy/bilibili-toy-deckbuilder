extends SceneTree
## Explicit first-clear cases and the complete 3x3x3 seal decision space.
## The save files are private to this fixture, including their backup slots.
const Registry=preload("res://scripts/registry.gd")
const Relics=preload("res://scripts/reliquary.gd")
const Book=preload("res://scripts/book.gd")
const Voyage=preload("res://scripts/voyage.gd")
class Post extends "res://scripts/main.gd":
	var disk={}
	func _write(path,data):
		disk[path]=JSON.stringify(data,"",false,true)
	func _read(path):
		if disk.has(path):return JSON.parse_string(disk[path])
		return {"muted":true} if path==SETTINGS else {}
	func _erase_backup():pass

var checks=0
var failures=0
var p
var book=Book.new()

func _initialize():call_deferred("_run")
func confirm(ok:bool,reason:String):
	checks+=1
	if ok:return
	failures+=1
	if failures<7:push_error(reason)

func go(action,arg=-1):
	p.t+=1
	p.act(action,arg)
func _profile():
	var record={}
	confirm(Registry.snapshot({"seas_by_hero":{"0":[1,1,"1",1.8,-5]},"bosses":[100,3,null]},0)=={"seas":[1],"bosses":[100]},"deduplicate local IDs")
	confirm(Registry.award(record,0,2,11).is_empty() and record.is_empty(),"wrong zone")
	for h in 4:
		for i in 72:confirm(Registry.card_open(record,h,i)==(i<52 or i>=64),"base 60 before hero clears")
		for sea in 6:
			var prior=Registry.snapshot(record,h)
			var alternatives=book.boss_pool(sea)
			for n in 3:
				var id=alternatives[n]
				var earned=Registry.award(record,h,sea,id)
				var expect=2 if n==0 else 0
				confirm(earned.get("cards",[]).size()==expect,"exactly two cards per hero per sea")
				var wanted=60+Relics.KEEPERS.find(id)
				confirm(earned.get("relic",-1)==(wanted if h==0 else -1),"one relic per keeper independent of hero")
				confirm(Registry.relic_open(record,wanted),"keeper's own relic opens")
				confirm(Registry.award(record,h,sea,id).is_empty(),"repeat clears never grant duplicates")
				confirm(Registry.snapshot(record,h).seas.size()==sea+1,"sibling clears share zone credit")
				confirm(sea not in prior.seas,"immutable captured zone pool")
				confirm(book.reward_ids(h,prior).size()==60+2*sea,"no current-run rewards")
				confirm(book.reward_ids(h,Registry.snapshot(record,h)).size()==62+2*sea,"next-run rewards")
				confirm((wanted in Relics.pool(h,prior))==(h>0),"immutable relic pool")
				for hero in 4:
					confirm(Registry.card_open(record,hero,52+2*sea)==(hero<=h),"per hero")
					confirm(wanted in Relics.pool(hero,Registry.snapshot(record,hero)),"shared relic")
				record=JSON.parse_string(JSON.stringify(record))
		confirm(book.collection_ids(h)==book.reward_ids(h,Registry.snapshot(record,h)),"72 collectible IDs")
		confirm(Relics.pool(h,Registry.snapshot(record,h)).size()==60,"36 common, 6 personal, 18 keeper")
	for id in Relics.Gifts.LIMIT:
		confirm(Registry.relic_open(record,id)==(id in Relics.catalogue()),"archived IDs stay closed "+str(id))
	confirm(not Registry.card_open(record,0,72) and not Registry.relic_open(record,186),"out of range")

func _truth():
	var d={"difficulty":5,"stage":"ending","page":{"won":true},"letters":["放海","守灯","归岸"],"upgrades":3,"light":false,"ship":[]}
	confirm(not Registry.completed(d),"need a witness")
	d.light=true
	confirm(Registry.completed(d),"fish witness")
	d.light=false
	d.ship=["parcel"]
	confirm(Registry.completed(d),"freight witness")
	d.page.won=false
	confirm(not Registry.completed(d),"losing does not open the envelope")
	d.page.won=true
	d.upgrades=2
	confirm(not Registry.completed(d),"three upgrades")
	d.upgrades=6
	d.letters[1]="放海"
	confirm(not Registry.completed(d),"distinct stamps")
	var tally=0
	var original=Registry.POCKETS.duplicate(true)
	for i in 3:
		for j in 3:
			for k in 3:
				var ok=Registry.delivered([i,j,k])
				confirm(ok==(i!=1 and j!=0 and k!=2),"puzzle solution for "+str([i,j,k]))
				tally+=int(ok)
	confirm(tally==8 and original==Registry.POCKETS,"eight legal choices, immutable envelope contents")
	confirm(not Registry.delivered([0,1,-1]),"must choose all three")

func _scene():
	seed(2345)
	p=Post.new()
	root.add_child(p)
	p.set_process(false)
	p._motion=false
	go("new")
	go("start")
	confirm(p.modal=="reel" and p.reel_id==0,"first intro")
	go("next_frame")
	go("back")
	confirm(p.modal=="" and p.v.d.stage=="region","intro dismissal returns to voyage")
	go("choose",0)
	confirm(p.v.d.map_id==0,"first zone")
	var original=p._read(p.SLOT)
	var boss=p.v.d.keepers[0]
	var rid=60+Relics.KEEPERS.find(boss)
	p._record_clear({"outcome":"lose","enemy":boss})
	p._record_clear({"outcome":"win","enemy":0})
	p._record_clear({"outcome":"win","enemy":30})
	confirm(not p.card_open(0,52) and not p.relic_open(rid),"losses, patrols, elites cannot award the stamp")
	# The main-scene integration test reaches this hook through full combat.
	p._record_clear({"outcome":"win","enemy":boss})
	confirm(p.modal=="receipt" and p._record.last_receipt.relic==rid,"physical receipt")
	confirm(p.card_open(0,52) and not p.card_open(1,52) and p.relic_open(rid),"new catalogue state")
	go("office_card",52)
	confirm(p.modal=="card" and p.cat_item=="0_52","view a new card")
	go("back")
	go("relic_detail",rid)
	confirm(p.modal=="relic_detail" and p._relic_id==rid,"view a new relic")
	go("back")
	go("back")
	confirm(p.modal=="" and p.v.d.unlocks.seas.is_empty(),"this voyage still frozen")
	var disk=p.disk.duplicate()
	p.queue_free()
	await process_frame
	p=Post.new()
	p.disk=disk
	root.add_child(p)
	p.set_process(false)
	confirm(p._can_continue and p.card_open(0,52) and p.relic_open(rid),"restart restores profile and pending voyage")
	go("resume")
	confirm(p.v.d.unlocks==original.voyage.unlocks and p.v.d.unlocks.bosses.is_empty(),"resuming a saved run cannot smuggle items into its offers")
	go("pause")
	go("home")
	go("new")
	go("start")
	go("confirm_start")
	confirm(p.v.d.unlocks.seas==[0] and p.v.d.unlocks.bosses==[boss],"next departure adopts new pools")
	confirm(p.modal=="" and p._modal_stack.is_empty(),"no repeat intro or stale overlay")
	go("home")
	go("new")
	go("crew",2)
	go("start")
	go("confirm_start")
	confirm(p.v.d.unlocks.seas.is_empty() and p.v.d.unlocks.bosses==[boss],"another courier shares relics only")
	go("puzzle")
	confirm(p.modal=="","no early access")
	# Test fixture, not an earned win. Full five-rank paths run separately.
	# normal ending + optional ending transition and reload without spoilers.
	var d=p.v.d
	d.chapter=3
	d.map_id=4
	d.history=[0,2,4]
	p._record.rank_clears={"2":4}
	d.difficulty=5
	p.difficulty=5
	d.upgrades=3
	d.light=true
	d.letters=["归岸","放海","守灯"]
	p.v._fourth()
	d.path=[1,2,0]
	d.seal_lifted=true
	p.v._ending(true)
	p.enter_stage()
	confirm(p._record.get("true_ready",false) and p._record.album.has("7") and not p._can_continue,"normal ending retained")
	go("finish")
	go("office",2)
	go("puzzle")
	for n in [1,3,8]:go("move_seal",n)
	go("deliver")
	confirm(p.modal=="puzzle" and p.puzzle_sent and not p._record.get("true_ending",false),"retry without loss")
	for n in [0,4,6]:go("move_seal",n)
	go("deliver")
	confirm(p.modal=="reel" and p.reel_id==2 and p._read(p.SETTINGS).true_ending,"finale immediately persists")
	for j in 5:go("next_frame")
	confirm(p.modal=="office" and p._record.messenger==2 and p._record.album.has("7"),"replay and hero-specific letter")
	go("reel",2)
	go("back")
	go("back")
	confirm(p.modal=="" and p.screen=="home","replay returns to menu")
	p.queue_free()
	await process_frame

func _run():
	_profile()
	_truth()
	await _scene()
	print("First clears and return letter: ",checks," checks, ",failures," failures.")
	quit(int(failures>0))
