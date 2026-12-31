extends SceneTree
## 问句是否像人物说的话仍由人读。这里拦截旧名、后台术语和未投递便能看到的解法。
const Foundation=preload("res://scripts/foundation.gd")
const Atlas=preload("res://scripts/tide_archive.gd")
const Trials=preload("res://scripts/sea_trials.gd")
const Shelf=preload("res://scripts/archive.gd")
const Ledger=preload("res://scripts/registry.gd")
const Shores=preload("res://scripts/shore_events.gd")
const Echoes=preload("res://scripts/shore_echoes_a.gd").LINES+preload("res://scripts/shore_echoes_b.gd").LINES
const Post=preload("res://scripts/office.gd")
const Book=preload("res://scripts/book.gd")
const Afterword=preload("res://scripts/keeper_afterword.gd")
const Last=preload("res://scripts/last_letter.gd")
const INTERNAL=["真结局","隐藏结局","普通结局","剧情条件","剧情线","终幕","隐藏路线","隐藏任务","推荐路线","流派推荐","构筑建议","最优解","解锁条件","触发条件","设计思路","测试用","开发中","局外成长","AI生成","TODO","待补充","待定文案","一键解锁"]
const UNREAD=["第四封","三种寄法都","三封信都","救一回灯鱼","寄牌三次","三场，每场","各盖一种","剧情","结局","折返重来","第五档","凑齐归岸","鲸就能","重温终","解法","升到最高","通关覆海"]
const PAYOUT=["奖励","获得","领取","邮贝","升级一张","升级1","回复生命","删牌","移除一张","必得","抽取","解锁","百分比","稀有度","卡池","可得","触发","掉落"]
var checks=0
var failures=0
var collected=0
var branches=0

func check(ok:bool,where:String):
	checks+=1
	if ok:return
	failures+=1
	if failures<=18:printerr("FAIL ",where)

func read_line(where:String,s:String,forbidden:Array=[]):
	collected+=1
	check(not s.strip_edges().is_empty(),where+" 空白")
	for word in forbidden:
		if s.contains(word):check(false,where+" 过早出现「"+word+"」")
	for word in ["遗物","，，","。。","！！","？？","，。","：：","undefined","<null>","%s","%d"]:
		if s.contains(word):check(false,where+" 用语或排版「"+word+"」")
	check(s.count("「")==s.count("」") and s.count("“")==s.count("”"),where+" 引号未配对")

func scan(dir:String):
	for sub in DirAccess.get_directories_at(dir):scan(dir.path_join(sub))
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with(".gd"):continue
		var lines=FileAccess.get_file_as_string(dir.path_join(file)).split("\n")
		for i in lines.size():
			var line=lines[i].strip_edges()
			if line.begins_with("#") or ('"' not in line and "'" not in line):continue
			for word in INTERNAL:
				if word in line:check(false,file+" "+str(i+1)+" 玩家文案出现内部用语「"+word+"」")
			if "遗物" in line:check(file=="voyage.gd" and 'value.replace("遗物",' in line,"旧称只能用于存档迁移 "+file)

class InkProbe:
	var all=""
	var colored=""
	func _width(line:String,_px:int)->float:return line.length()*18.
	func txt(_rect:Rect2,line:String,_fs:int,tint:Color,_align:int):
		all+=line
		if tint==Color("a72b1b"):colored+=line

func intent_ink():
	# Even in a gap too narrow for a whole term, both fragments must be
	# tinted. Repeated terms on later rows use offsets in the full copy.
	var intel=preload("res://scripts/intel.gd")
	var body="击破护盾后，攻击降至6点。下轮获得4点护盾。"
	var marks=intel._terms.scan(body)
	for cut in range(1,body.length()):
		var proof=InkProbe.new()
		intel.ink_line(proof,Rect2(0,0,500,30),body.left(cut),18,marks,0)
		intel.ink_line(proof,Rect2(0,30,500,30),body.substr(cut),18,marks,cut)
		check(proof.all==body and proof.colored=="击破护盾下轮护盾","拆招换行丢字或漏色 "+str(cut))

func read_terms(terms,line:String,tag:String):
	var cursor=0
	var marks=terms.scan(line)
	for mark in marks:
		check(mark[0]>=cursor and mark[1]>mark[0] and mark[1]<=line.length(),tag+" 词条越界或重叠")
		check(not str(terms.TERMS.get(mark[2],"")).is_empty(),tag+" 缺少词条 "+mark[2])
		cursor=mark[1]
	return marks

func exact_terms(terms,line:String)->Array:
	var out=[]
	for mark in terms.scan(line):out.append(line.substr(mark[0],mark[1]-mark[0]))
	return out

func _init():
	scan("res://scripts")
	check(Foundation.LETTER_MARKS==Atlas.STAMPS and Foundation.HEROES.size()==4,"投递员与印记")
	check(Shelf.TABS[1]==Foundation.KEEPSAKE and Shelf.TABS[-1]==Foundation.CORRESPONDENCE,"图鉴术语")
	check(Shelf.CLUES.size()==Atlas.EPILOGUES.size(),"未读信封数量")
	for i in Shelf.CLUES.size():
		read_line("信封 "+str(i),Shelf.CLUES[i],UNREAD)
		check(not Shelf.CLUES[i].contains(Atlas.EPILOGUES[i][0]),"信封露出信题")
	for rub in [false,true]:
		var words=Ledger.letterbox(false,false,rub)
		check(words.size()==4,"信箱行数")
		for line in words:read_line("信箱 "+str(rub),line,UNREAD+["送达条件","回寄","覆海","点亮","达成","激活"])
	for page in Shelf.MANUAL:
		read_line("手记 "+page[0],page[0]+page[1],UNREAD+["奖励池","强度","玩家","难度系数","请注意"])
	check(Foundation.TRIAL_HEADING in Shelf.MANUAL[0][1],"手记缺少查阅入口")
	for i in range(1,Trials.LAST+1):
		for rule in Trials.rules(i):
			read_line(Trials.NAMES[i],rule,UNREAD+Foundation.HEROES+["来信","线索","点意图看解法","攻略","门槛"])
	intent_ink()
	var book=Book.new()
	var faces=preload("res://scripts/cards_terms.gd").new()
	var gifts=preload("res://scripts/relic_terms.gd").new()
	check(exact_terms(gifts,"剩余能量，恢复12点能量，抽10张牌。")==["能量","恢复12点能量","抽10张牌"],"能量或抽牌标记不完整")
	check(exact_terms(gifts,"本轮力量增加1。")==["力量"],"力量只亮了半个词")
	check(exact_terms(faces,"上张是刃牌时，与上张不同色时。")==["上张","刃牌","与上张不同色"],"花色条件被截断")
	check(faces.words({"text":"抽2张牌。","kind":"card","suit":0}).is_empty(),"未写在牌面上的邮戳不应出现")
	for h in Foundation.HEROES.size():
		read_line("人物 "+str(h),book.hero(h).lore,UNREAD)
		for id in book.collection_ids(h)+[book.thread_card(h,0),book.thread_card(h,1),book.thread_card(h,2),book.thread_card(h,3)]:
			for suffix in ["","+"]:
				var c=book.card(id+suffix)
				read_line(id+suffix,c.name+" "+c.text)
				var marks=read_terms(faces,c.text,c.name)
				for term in faces.words(c):
					check(marks.any(func(m):return m[2]==term) or (c.kind=="power" and term=="能力"),c.name+" 词条和牌面不符 "+term)
				if c.kind=="power":check(c.passive in c.text and c.passive!="",c.name+" 能力图标和牌面用语不符")
	for i in Foundation.RELICS:
		var item=book.relic(i)
		read_line("信物 "+item.name,item.text)
		check(not read_terms(gifts,item.text,item.name).is_empty(),item.name+" 缺少信物说明")
	for id in book.enemy_ids():
		var e=book.enemy(id)
		read_line("意图 "+e.name,e.trait+e.counter,UNREAD)
	var seen=[]
	for boss in Foundation.KEEPER_ORDER:
		var page=Afterword.page(boss)
		check(not page.is_empty(),"漏写守门人 "+str(boss))
		if page.is_empty():continue
		read_line("赠礼 "+str(boss),page.title+page.text,UNREAD+PAYOUT)
		check(page.title not in seen and page.text.length() in range(35,73),"赠礼标题或篇幅 "+str(boss))
		seen.append(page.title)
	for passage in [Last.ARRIVAL]+Last.WAY+[Last.REST,Last.BEAST,Last.LOST,Last.WON]:
		read_line("旧邮局",passage,UNREAD+PAYOUT)
		check(passage.length() in range(35,73),"旧邮局篇幅 "+passage)
	check(not ("摊开簿子" in Last.WON or "翻开值夜簿" in Last.WON),"玩家还没翻簿子，正文先替他翻了")
	for i in Shores.ENTRIES.size():
		var scene=Shores.ENTRIES[i]
		read_line("靠岸 "+str(i),scene[0]+scene[1],UNREAD)
		check(Echoes[i].size()==scene[2].size(),"回声与选项数不符")
		for j in scene[2].size():
			var line=scene[2][j][0]
			var echo=Echoes[i][j]
			var loc=str(i)+"."+str(j)
			read_line("决定前 "+loc,line,UNREAD+PAYOUT)
			read_line("决定后 "+loc,echo)
			check(not echo in scene[1] and not echo in line,loc+" 回声提前出现")
			branches+=1
	for i in Post.REELS.size():
		for caption in Post.REELS[i]:
			if caption!="@":read_line("过场 "+str(i),caption,UNREAD if i<2 else [])
	print("文案复核  ",collected," 段  ",branches," 个选择  ",checks," 项  ",failures," 处问题")
	quit(int(failures>0))
