extends RefCounted
## Seek an authored itinerary by replaying its public actions. No save-file
## writes, stat changes, fabricated cards or enemy-plan overrides.
const Review=preload("res://tests/level_review.gd")
const Voyage=preload("res://tests/archived_voyage.gd")
const Fight=preload("res://tests/archived_fight.gd")

static func move(f,code:String)->bool:
	if code=="0":return f.aim(0)
	if code=="<":return f.aim(1)
	if code==">":return f.aim(2)
	if code==".":return f.end_turn()
	if code in "123":return f.ability(int(code)-1)
	if code in Review.REPLY:return f.has_method("play_legacy") and f.play_legacy(Review.REPLY.find(code))
	if code in Review.HAND:return f.play(Review.HAND.find(code))
	return f.mail(Review.HAND.find(code.to_lower()))

static func open(tag:String)->Dictionary:
	var key=tag[0]
	var node=tag.substr(1)
	var route=Review.ROUTES[key]
	var v=Voyage.new()
	v._start_chart(route.start[0],route.start[1],route.start[2],route.start[1]==4)
	for chapter in route.chart.size():
		var stations=route.chart[chapter].split("/")
		for i in stations.size():
			var current="%d.%d"%[chapter+1,i]
			for token in stations[i].split(" ",false):
				if token.begins_with("!"):
					var info=v.info()
					var f=Fight.new()
					f.start(v.d,info.enemy,info.elite,info.battle_seed)
					var battle=token.substr(1)
					if current==node:return {"voyage":v,"fight":f,"keys":battle}
					for k in battle:
						if not move(f,k):
							push_error("Invalid replay "+key+current+" "+k)
							return {}
					if not v.finish_battle(f.view()):
						push_error("Invalid battle result "+key+current)
						return {}
				else:
					var arg=int(token.substr(1)) if token.length()>1 else -1
					var ok=v.scout_cards(arg) if token[0]=="z" else v.act("voy_"+Review.COMMANDS[token[0]],arg)
					if not ok:
						push_error("Invalid route "+key+current+" "+token)
						return {}
	push_error("No battle at "+tag)
	return {}
