extends "res://tests/courier_balance.gd"
## 前三个起点共用折帆集，另四个固定起点补全回信港和全部首章守门人。
## 读牌器只看明牌、公开招式与本轮出牌，拒收组只过滤新增卡，信物、升级和删牌仍可用。
## 可选参数 report=绝对路径。这里只测首章，后两章由 courier_balance 单列。
const MORE=[1,2,5,6]

func _initialize():
	reader=preload("res://tests/courier_reader.gd")
	var results=[]
	var cleared=[0,0]
	var bosses=[]
	var report_path=""
	var per_hero=[]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("report="):report_path=arg.trim_prefix("report=")
	for h in 4:
		var per=[0,0]
		for n in SEEDS+MORE:
			for k in 2:
				var row=_sail(h,n,"reader_starter" if k==0 else "reader",true)
				if row.is_empty():
					quit(1)
					return
				var chapter=row.chapters[0]
				var last=chapter.battles.back()
				if last.kind=="boss" and last.id not in bosses:bosses.append(last.id)
				if k==0:
					for code in row.deck:
						if code.trim_suffix("+") not in row.start:_fail("拒收组混入了新牌 "+code)
				if row.first_clear:
					cleared[k]+=1
					per[k]+=1
					if last.kind!="boss" or not last.won or last.settled!=last.max_hp:_fail("回满时点错误")
					if k==0:_fail("拒收组突破首章，复查起点 "+str([h,n,last.name,last.after,row.relics]))
				results.append(row)
		per_hero.append(per)
	if bosses.size()!=6:_fail("守门人覆盖不足 "+str(bosses))
	if results.size()!=56:_fail("缺少同起点对照")
	print("首章对照 · 拒收 / 常规 ",cleared," ，四人 ",per_hero,"，守门人 ",bosses)
	if report_path!="":
		var file=FileAccess.open(report_path,FileAccess.WRITE)
		if not file:_fail("无法写入对照记录")
		else:
			file.store_string(JSON.stringify(results))
			file.close()
	quit(int(errors!=0))
