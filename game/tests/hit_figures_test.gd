extends SceneTree
## Regression tests for real receipts, same-beat effects, new guards, quick
## inputs and reduced motion. This script does not read or write a profile.
const Stage=preload("res://scripts/stage_fight.gd")
const Maps=preload("res://scripts/voyage.gd")
const Board=preload("res://scripts/battle_view.gd")
const Figures=preload("res://scripts/hit_figures.gd")
const Score=preload("res://scripts/score.gd")
var failures=0
var checks=0

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func _pair():
	var v=Maps.new()
	v.start(0,1,111)
	var f=Stage.new()
	for n in range(1,25):
		f.start(v.d,0,false,n)
		if "0_03" in f.s.hand:break
	var ix=f.s.hand.find("0_03")
	check(ix>=0,"two strikes")
	var before=f.view()
	f.start_contacts(false)
	check(f.play(ix),"legal attack")
	var after=f.view()
	var board=Board.new()
	var contacts=f.take_contacts()
	board.feedback(before,after,"play",7234.,ix,contacts)
	var e=board._events[0]
	var hits=board.figures
	var t=e.time+e.foe_time
	check(hits.active(t-.001,true).is_empty(),"before impact")
	var first=hits.active(t+.001,true)
	check(first.size()==1 and first[0].loss==5 and not first[0].guard,"first five")
	var next=hits.active(t+Score.FOLLOW+.001,true)
	check(next.size()==2 and next[1].loss==5 and next[1].lane!=first[0].lane,"two separate fives late in a long run")
	check(hits.active(t+1.1,true).is_empty(),"ink expired")
	hits.still(before,after,0.,"play")
	var still=hits.active(.05,false)
	check(still.size()==1 and still[0].loss==10 and still[0].still and not still[0].guard,"no-motion total")
	check(hits.active(.1,true).is_empty(),"setting toggle")
	check(f.view()==after,"observation affected game state")

func _many():
	var ink=Figures.new()
	var gauges={-1:[{"at":.09,"delta":Vector2i(-3,0)}],0:[{"at":.12,"delta":Vector2i(0,-4)},{"at":.156,"delta":Vector2i(-14,0)},{"at":.156,"delta":Vector2i(-6,0)}],
		1:[{"at":.19,"delta":Vector2i(0,-6)}],2:[{"at":.22,"delta":Vector2i(3,1)}]}
	ink.receive({"gauges":gauges,"time":1.,"action":"play"})
	check(ink.active(1.15,true).is_empty(),"no health loss before armor breaks")
	var batch=ink.active(1.18,true)
	check(batch.size()==1 and batch[0].slot==0 and batch[0].loss==20 and not batch[0].guard,"combined only same-beat health loss")
	batch=ink.active(1.24,true)
	check(batch.size()==2 and batch[1].slot==1 and batch[1].loss==6 and batch[1].guard,"shield only, no false damage on healing unit")
	ink.clear()
	ink.receive({"gauges":gauges,"time":0.,"action":"end"})
	check(ink.active(.31,true).size()==1,"turn guard expiry not damage")
	ink.still({"targets":[{"hp":20,"block":4},{"hp":10,"block":0}]},{"targets":[{"hp":20,"block":0},{"hp":3,"block":0}]},1.,"play")
	batch=ink.active(1.,false)
	check(batch.size()==2 and batch[0].guard and batch[1].slot==1 and batch[1].loss==7,"quiet multi target")
	check(ink.active(2.,false).is_empty(),"quiet ink expired")
	ink.clear()
	for i in 12:
		ink.receive({"gauges":{0:[{"at":.02*i,"delta":Vector2i(-i-1,0)}]},"time":2.,"action":"play"})
	batch=ink.active(2.23,true)
	check(batch.size()==5 and batch[0].loss==8 and batch[4].loss==12,"rapid strike lane reuse")
	var lanes=[]
	for item in batch:
		check(item.lane not in lanes,"two hits sharing a lane")
		lanes.append(item.lane)
	check(ink.active(2.23,true)==batch,"repeat paint is stable")
	check(ink.active(2.3,false).is_empty(),"no stale hits when reduced motion is enabled")

func _init():
	_pair()
	_many()
	print("Hit figures ",checks," checks, ",failures," failures")
	quit(int(failures>0))
