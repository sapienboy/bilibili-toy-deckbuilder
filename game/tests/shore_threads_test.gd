extends SceneTree
## 按三次亲手选择走遍四件事。事件的落账与读档由航程层另验。
const Threads=preload("res://scripts/shore_threads.gd")
const Existing=preload("res://scripts/shore_events.gd")
const Keepsakes=preload("res://scripts/shore_return.gd")
const CLOSED=["获得","奖励","专属牌","信物","抽取","解锁","回复生命","邮贝","真结局","路线","thread_"]
var fails=0
var pages=0
var options=0
var longest=0
var endings={}
var names={}

func check(ok:bool,where:String):
	if ok:return
	fails+=1
	if fails<12:printerr("FAIL ",where)

func readable(s:String,n:int,where:String):
	check(not s.strip_edges().is_empty() and s.length()<=n,where+" 长度 "+str(s.length()))
	check(s.count("“")==s.count("”") and s.count("「")==s.count("」"),where+" 引号")
	for word in CLOSED:
		check(not word in s,where+" 提前说出 "+word)

func visit(story:int,path:Array):
	var step=path.size()
	var id=60+story*3+step
	var prefix="%d %s"%[id,str(path)]
	var prior=path.duplicate()
	var page=Threads.entry(id,path)
	pages+=1
	check(page.size()==3 and page[2].size()==3,prefix+" 页形")
	readable(page[0],9,prefix+" 题")
	readable(page[1],80,prefix+" 文")
	longest=maxi(longest,page[1].length())
	check(names.get(page[0],id)==id,prefix+" 同名")
	names[page[0]]=id
	check(not endings.has(page[1]),prefix+" 没有留下前一次选择的痕迹")
	endings[page[1]]=true
	var labels=[]
	var reactions=[]
	for i in 3:
		var action=page[2][i]
		var where=prefix+" / "+str(i)
		options+=1
		check(action.size()==4 and action[3]==0,where+" 费用")
		readable(action[0],15,where+" 选项")
		check(Keepsakes.ITEMS[story][0] not in action[0],"选项先报出整件信物 "+where)
		var reaction=Threads.echo(id,path,i)
		readable(reaction,28,where+" 回音")
		check(action[0] not in labels and reaction not in reactions and reaction not in page[1],where+" 分支")
		labels.append(action[0])
		reactions.append(reaction)
		if step==2 and i<2:
			check(action[1]==["thread_card","thread_relic"][i] and action[2]==story,where+" 物件")
		else:
			check(action[1] in ["gold","heal","max","thread_keep"],where+" 普通回应")
			check(action[2]==0 if action[1]=="thread_keep" else action[2]>0,where+" 份量")
		if step<2:visit(story,path+[i])
	check(path==prior and page==Threads.entry(id,path),prefix+" 重读")
	page[2][0][0]="临时划去"
	check(Threads.entry(id,path)[2][0][0]==labels[0],prefix+" 污染下一航次")

func _init():
	for page in Existing.ENTRIES.slice(0,60):names[page[0]]=-1
	for story in 4:visit(story,[])
	check(pages==52 and options==156 and endings.size()==52,"四路分支")
	check(Threads.entry(59,[]).is_empty() and Threads.entry(72,[]).is_empty(),"事件号越界")
	print("SHORE THREADS  %d scenes / %d choices / longest %d chars / %d failed"%[pages,options,longest,fails])
	quit(1 if fails else 0)
