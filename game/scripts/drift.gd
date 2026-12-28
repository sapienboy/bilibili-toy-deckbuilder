extends RefCounted
## 一艘迟到十三年的纸船。沿途修补，或拿起替它保存的三件旧物。
const CROSSING = [[9,4],[0,2],[10,7],[1,5],[5,8],[4,3]]
const PARTS = ["船桅","红帆","夜灯"]
const VOYAGES = [
	["折船的男孩","没了桅杆的纸船撞上栈桥。船头折歪了，左边翘起个小角。舱里塞着张纸条。“师傅，能不能修好它？我得去接爸爸下班。”纸上写的日子，是十三年前。"],
	["缝帆的少年","缝帆的少年咬断线头。“师傅，您见过一条纸船吗？船头左边翘起个小角。我小时候故意折歪的，好叫我爹一眼就认出来。”"],
	["掌灯的船匠","船匠摊开纸条，还是小孩的字。他用满是茧的拇指，把纸船左边那一角又挑高了些。“我都到爹当年的岁数了。就想问问，他最后看见岸上的灯没有。”"]
]
const JOBS = [
	["借一把顺风","art_count","发动一次合印","免费升级一张牌"],
	["描一幅回家图","plays","打出至少6张牌","免费移除一张牌"],
	["赶在退潮之前","turn","限%d轮内战胜","生命上限与生命各加4"]
]
const ARRIVALS = [
	"船桅上新刻了个小字。凑近看，是歪歪扭扭的一声“爸”。",
	"红帆展开，缝在里面的小口袋里藏着一张旧船票。座号十八。",
	"灯芯点亮。海那头有位水手用手挡住风，也点起了一盏。"
]
const LESSONS = [
	[
		"阿翎跑出老远，忽然停了。小时候，娘也总在门口等一等，听见身后那串小跑的脚步追上来，才往前走。",
		"点完名，钟伯照旧要把册子合上。手伸到一半，舱里静悄悄的。十七个人还在等他报到。",
		"砚璃把一个小小的梦收进衣袖。水母伸出一根须，轻轻勾住她的手指。“那你呢？你想做什么梦？”",
		"橘九把草帽往下一压。“第十二封可不白写。等我回来收账。”临走又把剩下的鱼干全带上了。"
	],
	[
		"阿翎记得收据背面那张风向图，娘画的。小巷拐了多少道弯，顺风就跟着拐了多少道。难怪那天跑得过潮水。",
		"那晚最后一道船令，钟伯总算想起来了。“活着的，回家！”他站到舵前，又给自己下了一遍。",
		"砚璃蹲下身，接过瓶里小姑娘递来的钥匙。“锁眼在哪儿呢？”小姑娘在门里头敲了敲。",
		"橘九借着烛火，在账上描出收据里的小爪印，挨着又按了一记。两枚爪印之间，恰好隔着它长大的距离。"
	]
]

static func job(i:int, chapter:int) -> Dictionary:
	var data=JOBS[i]
	var limit=chapter+2 if i==2 else (6 if i==1 else 1)
	return {"index":i,"title":data[0],"field":data[1],"goal":limit,
		"objective":data[2]%limit if i==2 else data[2],"benefit":data[3]}

static func fulfilled(objective:Dictionary, view:Dictionary) -> bool:
	match objective.index:
		0:
			return view.get("art_count",0)>0
		1:
			return int(view.get(objective.get("field","total_3colors"),0))>=objective.goal
		2:
			return int(view.get("turn",99))<=objective.goal
	return false

static func arrive(d:Dictionary) -> String:
	var scene=VOYAGES[d.chapter-1][1]
	if d.chapter>1:
		var previous=d.cargo_log.back() if not d.cargo_log.is_empty() else ""
		if previous=="sent":
			scene+="他一眼就认出了你寄来的"+d.ship.back()+"。"
		elif previous=="lost":
			scene+="上回误了船期，寄去赔不是的那封信，他也折成了船。"
		elif previous=="dock":
			scene+="他拍了拍船底。那块木板上，还留着上回在船坞忙活的手印。"
	return scene
