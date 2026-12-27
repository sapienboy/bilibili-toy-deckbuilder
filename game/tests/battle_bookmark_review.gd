extends "res://tests/interaction_review.gd"
## Real battle bookmarks plus viewport input. Pass the same arguments as the
## hand/power HUD review. No energy, HP, stamps or RNG overrides.
const Bookmark=preload("res://tests/route_bookmark.gd")

func load_scene(tag:String,action_count:int,new_entry:bool=false):
	spot=tag+" #"+str(action_count)
	var state=Bookmark.open(tag)
	check(not state.is_empty(),"missing bookmark")
	p._motion=true
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result={}
	p._transition=-1
	p._flash_until=-1
	p._until=0
	p.selected=-1
	p.modal=""
	p.screen="run"
	p.v=state.voyage
	p.fight=state.fight
	p.crew=p.v.d.hero
	for i in action_count:
		check(Bookmark.move(p.fight,state.keys[i]),"route diverged")
	p.board=preload("res://scripts/battle_view.gd").new()
	if new_entry:
		check(action_count==0,"cannot arm an encounter already in progress")
		p.board.arm_arrival()
	p.intel.clear()
	await frame()
	await frame()
