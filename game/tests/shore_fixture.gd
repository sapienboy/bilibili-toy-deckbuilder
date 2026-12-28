extends RefCounted
## 海图试样只预填上一章已经拿到的信件。靠岸、预览、结算和读档走正式接口。
const V=preload("res://scripts/voyage.gd")
static func setup(hero:int,chapter:int,serial:int):
	var v=V.new()
	v.start(hero,1,serial)
	var d=v.d
	for j in chapter-1:
		d.history.append(v.info().options.front().arg)
		d.letters.append(V.Tide.STAMPS[j])
		d.chapter+=1
		d.talent=0
		if j==1:d.awakening=0
		v._region_page()
	return v

static func enter(v):
	v.act("voy_region",v.info().options.front().arg)
	if v.d.chapter==1:v.act("voy_relic",v.info().options.front().arg)

static func offered(h:int,story:int):
	var serial=9 if story<0 else [9,10,13,22][story]
	var v=setup(h,2 if story<0 else 3,serial)
	if story>=0:
		var id=60+story*3
		v.d.seen_events=[id,id+1]
		v.d.errand={"start":id,"picks":[0,1]}
	enter(v)
	var port=v.info().options.filter(func(entry):return entry.kind=="event" and not entry.has("service")).front()
	v.act("voy_node",port.arg)
	return v
