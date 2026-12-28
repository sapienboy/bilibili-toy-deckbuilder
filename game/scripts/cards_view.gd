extends RefCounted
## The four letterpresses use different metals and silhouettes. The suit stamp
## always lives at the upper right, independent of class and of rarity.

const RANK_NAMES=preload("res://scripts/foundation.gd").RARITIES
const RANK_METALS = ["#e5e6e1", "#fff1d8", "#7ce0ff", "#e0b4ff", "#ffe078"]
const SUIT_NAMES = ["刃", "潮", "星"]
const SUIT_COLORS = ["#ff9475", "#76ead8", "#d1b1ff"]
const SUIT_INKS = ["#962f28", "#0d615f", "#593781"]

# Ground ink, printing ink, metal, warm paper, flash.
const PLATES = [
	["#441725", "#9d302e", "#fac782", "#fff0d8", "#ff9463"],
	["#082938", "#15595e", "#dbac6d", "#e3ede3", "#75e3d2"],
	["#211937", "#49396f", "#d6b6ed", "#f2e8f6", "#c7a5fa"],
	["#42291c", "#a74d1d", "#ffdb86", "#fff1cf", "#ffbc58"]
]

const MASK = Color(0.008, 0.028, 0.051, 0.94)
const CREAM = Color("#fff5df")
const INK = Color("#182031")
const JADE = Color("#9bf5db")
var _printed = {}
var _blocks = {}
var _stock=preload("res://scripts/card_stock.gd").new()
var _tales=preload("res://scripts/card_tales.gd").new()
var terms=preload("res://scripts/cards_terms.gd").new()
var hazards=preload("res://scripts/hazard_view.gd").new()
var _paper_id=""
var _paper_rect=Rect2()
var _marked_art=Rect2()
var _marks={}

func keeps_word(p,index:int,card:Rect2)->bool:
	if index<0 or not card.has_area() or not card.has_point(p.mouse):return false
	if index>=p.fight.s.hand.size() or p.board.sheets._starts.has(index):return false
	# On compact screens an unselected face can cover two adjacent slots.
	# Keep the swipe lanes active until the player selects a face to read.
	if p.pocket and p.selected!=index:return false
	return not terms.pointed(p,p.fight.s.hand[index],card).is_empty()

func hand_notes(p,index:int,card:Rect2):
	if index<0 or not card.has_area() or p.scrub_index>=0 or p.lifting or p._reading_card or p.modal!="":return
	if index>=p.fight.s.hand.size() or p.intel.pinned!="":return
	if p.board.sheets._starts.has(index):return
	var id=p.fight.s.hand[index]
	var notes=hazards.notes(p.fight,index,id,terms)
	var word=terms.pointed(p,id,card)
	if word!="":notes.append(word)
	elif id!="wet" and p.selected==index:notes.append_array(terms.words(p.book.card(id)))
	terms.popup(p,notes,card,true)

func read_notes(p,id:String,card:Rect2,index:int=-1):
	var notes=hazards.notes(p.fight,index,id,terms) if index>=0 else []
	if id!="wet":notes.append_array(terms.words(p.book.card(id)))
	terms.popup(p,notes,card)

func _impression(p, r:Rect2, kind:String, dye:int) -> void:
	var id=kind+str(dye)
	if not _blocks.has(id):
		var content = ""
		var w = 128
		var h = 128
		match kind:
			"seal":content=_wax(dye)
			"binding":
				w=344
				h=500
				content=_binding(dye)
		var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke-linecap="round" stroke-linejoin="round">'%[w,h]
		var image=Image.new()
		if image.load_svg_from_string(svg+content+'</svg>')!=OK:
			push_error("Could not print "+kind)
			return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_blocks[id]=ImageTexture.create_from_image(image)
	p.draw_texture_rect(_blocks[id],r,false)



func _wax(suit:int) -> String:
	return """
	<defs><linearGradient x2=".1" y2="1" id="wax">
	<stop stop-color="%s"/><stop offset=".35" stop-color="%s"/><stop offset=".61" stop-color="%s"/><stop offset="1" stop-color="#291424"/>
	</linearGradient></defs>
	<path d="M26 9Q36 13 48 4Q62-1 76 9Q94 1 103 20Q127 25 119 40Q131 54 121 68Q130 90 110 94Q107 116 90 114Q73 131 58 119Q32 127 26 110Q4 109 9 88Q-3 78 6 63Q-2 49 9 37Q6 18 26 9Z" fill="url(#wax)" stroke="#331922" stroke-width="4"/>
	<circle cx="63" cy="62" r="51" fill="url(#wax)" stroke="#241421" stroke-width="4"/>
	<circle cx="63" cy="62" r="44" fill="%s" stroke="%s" stroke-width="3.5"/>
	<path d="M17 48Q24 12 62 13M77 14Q107 24 110 53M28 95Q54 120 84 106" fill="none" stroke="%s" stroke-width="4"/>
	<path d="M25 24Q48 3 71 13M95 102L105 92" stroke="#fff4d1" stroke-width="2" opacity=".76"/>
	"""%[SUIT_COLORS[suit],SUIT_INKS[suit],SUIT_INKS[suit],SUIT_INKS[suit],SUIT_COLORS[suit],SUIT_COLORS[suit]]





func _binding(rank:int) -> String:
	# The backing card occupies (8,18) .. (336,492). All cuts, peaks and
	# clasps stay in the 8 px side gutters, clear of adjacent cards in hand.
	var colours=[
		["#efcb98","#c4ab89","#776063","#3c3342"],
		["#fff4ce","#ecc489","#ac6938","#5c3429"],
		["#e4fffc","#83e6ff","#3490d4","#14375d"],
		["#fff3fd","#f09eff","#a55ade","#45206f"],
		["#fff5a4","#ffd45e","#ed8729","#702323"]
	][rank]
	var s="""
	<defs>
	 <linearGradient id="ridge" x2=".14" y2="1">
	  <stop stop-color="%s"/><stop offset=".18" stop-color="%s"/><stop offset=".43" stop-color="%s"/>
	  <stop offset=".57" stop-color="%s"/><stop offset=".73" stop-color="%s"/><stop offset="1" stop-color="%s"/>
	 </linearGradient>
	 <linearGradient id="metal" x2=".18" y2="1">
	  <stop stop-color="#fff7cb"/><stop offset=".22" stop-color="#f5c566"/><stop offset=".42" stop-color="#944a25"/>
	  <stop offset=".64" stop-color="#fff2b0"/><stop offset=".82" stop-color="#e39546"/><stop offset="1" stop-color="#7c4126"/>
	 </linearGradient>
	 <linearGradient id="gem" x2=".12" y2="1">
	  <stop stop-color="#fff"/><stop offset=".22" stop-color="%s"/><stop offset=".6" stop-color="%s"/><stop offset="1" stop-color="%s"/>
	 </linearGradient>
	</defs>
	"""%[colours[0],colours[1],colours[3],colours[0],colours[1],colours[3],colours[0],colours[2],colours[3]]
	for flip in [false,true]:
		var move='translate(344,0) scale(-1,1)' if flip else 'translate(0,0)'
		s+='<g transform="'+move+'">'
		if rank==0:
			s+="""
			<path d="M13 82V459Q13 485 34 486H106M58 23H146" fill="none" stroke="url(#ridge)" stroke-width="2.3"/>
			<path d="M15 465L33 471 49 486H23Z" fill="url(#ridge)" stroke="#46292c" stroke-width="2"/>
			<path d="M29 478L40 478" stroke="#ffe2b3" stroke-width="2"/>
			"""
		if rank==1:s+=_cord()
		if rank==2:s+=_breaker()
		if rank==3:s+=_lionfish()
		if rank==4:s+=_phoenix()
		s+='</g>'
	if rank==1:
		s+="""
		<path d="M118 26Q147 29 167 14C182-2 212 14 202 27Q193 42 173 27T145 17Q131 29 145 35C156 42 174 22 184 20Q203 19 217 25" fill="none" stroke="#3d2025" stroke-width="11"/>
		<path d="M118 26Q147 29 167 14C182-2 212 14 202 27Q193 42 173 27T145 17Q131 29 145 35C156 42 174 22 184 20Q203 19 217 25" fill="none" stroke="url(#ridge)" stroke-width="7.5"/>
		<path d="M116 25Q138 29 161 16M149 14Q161 11 177 29M186 16Q191 15 197 18" fill="none" stroke="#ffebc3" stroke-width="1.8"/>
		"""
	if rank==2:
		s+="""
		<circle cx="172" cy="29" r="16" fill="#10243e" stroke="url(#ridge)" stroke-width="3.5"/>
		<path d="M172 5Q175 17 181 22A12 12 0 1 1 163 22Q169 16 172 5Z" fill="url(#gem)" stroke="#e0ffff" stroke-width="2"/>
		<path d="M170 20Q157 28 168 33" fill="none" stroke="#fff" stroke-width="2.7"/>
		"""
	if rank==3:
		s+="""
		<path d="M172 3Q177 19 199 24Q181 32 172 57Q162 32 145 24Q167 19 172 3Z" fill="#391850" stroke="url(#metal)" stroke-width="3"/>
		<path d="M172 9L185 26 172 46 159 26Z" fill="url(#gem)" stroke="#fdc9ff" stroke-width="2.5"/>
		<path d="M172 10L168 26 172 43 159 26Z" fill="#fff2fb" opacity=".63"/>
		<path d="M173 16L177 26H168Z" fill="#fff"/>
		"""
	if rank==4:
		s+="""
		<path d="M172 2Q180 14 190 19L201 13Q196 34 180 46L172 63 164 46Q146 33 143 13L154 19Q165 14 172 2Z" fill="url(#metal)" stroke="#5d251d" stroke-width="3"/>
		<circle cx="172" cy="29" r="14" fill="#781d20" stroke="#ffe194" stroke-width="2.5"/>
		<path d="M172 14L183 28 172 45 161 28Z" fill="#d5301c" stroke="#8c1914" stroke-width="1.5"/>
		<path d="M172 14L174 27 161 28Z" fill="#ffefac"/><path d="M161 28L174 27 172 45Z" fill="#ff7921"/>
		<path d="M172 47V54M156 27L150 21M188 27L194 21" stroke="#fffac9" stroke-width="2"/>
		"""
	return s

func _cord()->String:
	var s="""
	<path d="M42 34Q12 41 13 76V454Q10 489 49 486H125M42 34Q76 18 155 25" fill="none" stroke="#422127" stroke-width="12"/>
	<path d="M42 34Q12 41 13 76V454Q10 489 49 486H125M42 34Q76 18 155 25" fill="none" stroke="#c58c4f" stroke-width="8.4"/>
	<path d="M38 35Q9 44 10 76V454Q9 488 48 489H125M42 34Q76 18 155 23" fill="none" stroke="#fff1bc" stroke-width="2.6"/>
	"""
	for j in 38:
		var y=79+j*10
		s+='<path d="M8 %dL17 %d" stroke="#51332c" stroke-width="2.2"/>'%[y+6,y]
		s+='<path d="M9 %dL16 %d" stroke="#ffe4ae" stroke-width="2.2"/>'%[y+3,y-1]
	for j in 7:
		var x=52+j*11
		s+='<path d="M%d 481l6 10" stroke="#643627" stroke-width="2.3"/>'%x
	s+="""
	<path d="M14 447Q17 473 42 464C62 455 70 481 41 483Q12 484 9 465C7 450 32 450 34 469L41 490" fill="none" stroke="#422127" stroke-width="11"/>
	<path d="M14 447Q17 473 42 464C62 455 70 481 41 483Q12 484 9 465C7 450 32 450 34 469L41 490" fill="none" stroke="url(#ridge)" stroke-width="7"/>
	<path d="M25 461Q36 465 41 486M19 476Q41 491 56 472" fill="none" stroke="#ffe4b8" stroke-width="2"/>
	"""
	return s

func _breaker() -> String:
	return """
	<path d="M16 59Q4 83 8 172Q13 273 8 426Q5 480 35 485L109 487M48 31Q116 24 168 29" fill="none" stroke="#163e5a" stroke-width="12"/>
	<path d="M16 59Q4 83 8 172Q13 273 8 426Q5 480 35 485L109 487M48 31Q116 24 168 29" fill="none" stroke="url(#ridge)" stroke-width="8"/>
	<path d="M19 58L10 139Q17 184 10 212Q13 302 11 403M44 489L99 489" fill="none" stroke="#dcfaff" stroke-width="2"/>
	<path d="M53 42Q73 5 109 19Q135 29 137 18Q134 10 126 17C123 3 146 3 153 15L168 31Q150 43 133 44C110 46 98 25 87 33Q79 44 91 45Q86 60 75 52Q66 46 74 35Z" fill="url(#ridge)" stroke="#0a3355" stroke-width="3"/>
	<path d="M87 33Q101 23 116 34T154 31Q141 37 136 31Q148 32 144 20Q136 31 119 25Q97 14 80 26Z" fill="#cffaff"/>
	<path d="M108 10L111 16 116 19 111 22 108 28 105 22 100 19 105 16Z" fill="white"/>
	<path d="M11 76Q-2 107 15 128Q26 140 11 166Q31 148 19 121Q9 104 22 96Z" fill="url(#ridge)" stroke="#194266" stroke-width="2"/>
	<g transform="translate(3 186) scale(.74 .62)">
	<path d="M12 408C-2 428 4 462 12 472Q19 495 44 492L121 486C87 482 96 464 79 462Q61 458 61 470Q62 477 73 472Q71 484 56 477Q48 462 38 460Q26 459 25 472C16 466 15 452 23 447Q32 443 30 454C44 451 32 427 23 432Q14 437 15 451Q8 438 12 408Z" fill="url(#gem)" stroke="#153759" stroke-width="3"/>
	<path d="M29 451Q33 430 19 439Q31 415 47 440Q44 432 39 430Q52 430 51 444Q44 441 43 450Q38 441 33 453ZM62 470C66 451 79 459 82 467Q74 463 69 469Z" fill="#e0ffff"/>
	<path d="M15 470Q27 492 74 486M17 455Q27 459 26 470Q30 462 35 466" fill="none" stroke="#daf6fb" stroke-width="2.5"/>
	<circle cx="30" cy="425" r="4.6" fill="#ffffff"/>
	<circle cx="45" cy="420" r="3.1" fill="#cffaff"/>
	</g>
	"""

func _lionfish() -> String:
	return """
	<path d="M11 70V456Q11 488 36 488H108M61 31L161 29" fill="none" stroke="#361d53" stroke-width="13"/>
	<path d="M11 70V456Q11 488 36 488H108M61 31L161 29" fill="none" stroke="url(#ridge)" stroke-width="8"/>
	<path d="M15 92V442M24 488H96" stroke="#fce7ff" stroke-width="2"/>
	<path d="M166 29Q141 13 120 3L126 18Q94 18 70 6L92 30 57 24Q72 43 104 42L94 56Q121 53 141 43L136 54Q156 48 166 29Z" fill="url(#gem)" stroke="#2d173d" stroke-width="3.2"/>
	<path d="M123 7L159 29 136 25ZM79 12Q114 26 128 25L140 29 95 24ZM69 29L141 32 92 38ZM106 50L148 35 128 46Z" fill="#fff0ff"/>
	<path d="M91 37Q121 43 152 34L127 37 82 26M114 18L141 20 157 29" fill="none" stroke="url(#metal)" stroke-width="2"/>
	<path d="M18 71L3 59 12 107 2 97Q9 126 17 142L24 176 25 123 31 97Z" fill="url(#ridge)" stroke="#38184b" stroke-width="2.4"/>
	<path d="M16 83L19 126 9 114 17 141" fill="#781da8" stroke="#f7d2ff" stroke-width="2"/>
	<path d="M18 100L16 81 11 74 15 98Z" fill="#fff"/>
	<g transform="translate(3 186) scale(.74 .62)">
	<path d="M10 458L3 405 15 419 34 398Q40 421 30 443Q43 438 50 426Q46 452 39 462L84 455 69 470Q90 470 111 485Q84 490 68 486L56 495 29 486 12 493Z" fill="url(#gem)" stroke="#27122e" stroke-width="3"/>
	<path d="M21 469L7 416 19 432 31 409 24 463 42 440 33 471 73 459 52 477 90 481 55 485Z" fill="#9837c6"/>
	<path d="M20 472L9 422M20 472L33 410M22 471L42 444M25 473L68 463M27 476L70 481" fill="none" stroke="#f9bfff" stroke-width="2.8"/>
	<path d="M13 469L26 460 39 476 22 488Z" fill="url(#gem)" stroke="url(#metal)" stroke-width="3"/>
	<path d="M25 465L23 480 18 470Z" fill="#ffedff"/>
	</g>
	"""

func _phoenix() -> String:
	return """
	<path d="M13 62V434Q8 470 42 486H118M35 32L156 28" fill="none" stroke="#6a2618" stroke-width="15"/>
	<path d="M13 62V434Q8 470 42 486H118M35 32L156 28" fill="none" stroke="url(#ridge)" stroke-width="10"/>
	<path d="M9 71V425M45 484H112" stroke="#ffedaf" stroke-width="2.5"/>
	<path d="M159 33Q125 1 79 16L38 3Q57 25 77 29L55 29Q66 44 100 44L79 51Q101 62 126 48L114 62Q139 60 159 33Z" fill="#8b381a" stroke="#461915" stroke-width="4"/>
	<path d="M159 33Q135 3 85 15L42 5Q65 24 90 24L69 23Q95 36 129 30L110 35Q139 47 159 33Z" fill="url(#metal)" stroke="#ffe1a4" stroke-width="2"/>
	<path d="M153 29Q133 23 108 26Q83 29 56 11Q80 22 108 20Q128 17 153 29Z" fill="#a44a21"/>
	<path d="M127 33Q89 36 65 30Q82 49 120 40L107 44Q134 47 149 35Z" fill="url(#ridge)" stroke="#ffd269" stroke-width="2"/>
	<path d="M131 39Q111 47 87 52Q106 59 126 47L121 55Q144 49 149 34Z" fill="url(#metal)" stroke="#ffe496" stroke-width="2"/>
	<path d="M81 15Q119 9 142 20M98 39L81 36M107 52L123 45M142 35L129 42" fill="none" stroke="#fffadc" stroke-width="2.3"/>
	<path d="M14 71Q-1 94 7 152L16 139Q24 169 15 214L30 193 24 173 28 117 41 125 23 85Z" fill="url(#metal)" stroke="#602512" stroke-width="2.8"/>
	<path d="M14 73L20 124 11 134 9 110 16 117Z" fill="#6b2b1c"/>
	<path d="M17 97Q31 124 17 159M21 167L22 190" fill="none" stroke="#fff6be" stroke-width="2.6"/>
	<path d="M14 280L7 311Q16 372 10 424L23 450Q29 411 21 375L23 319Z" fill="url(#metal)" stroke="#6b2b17" stroke-width="2.1"/>
	<path d="M16 302V426" stroke="#fff5ab" stroke-width="2.2"/>
	<g transform="translate(3 186) scale(.74 .62)">
	<path d="M18 461Q-7 403 19 385Q26 407 32 421Q44 437 38 456Q61 453 86 474L121 485Q91 498 49 484L52 495 16 486Z" fill="url(#ridge)" stroke="#622017" stroke-width="3"/>
	<path d="M23 472Q7 432 15 411Q17 442 28 447L24 419Q40 444 36 465L42 455Q50 452 72 469Q55 465 44 468Q84 486 114 485Q83 497 23 472Z" fill="url(#metal)" stroke="#5a2217" stroke-width="2.5"/>
	<path d="M28 464L19 423 32 454M41 481L89 486M36 470Q45 461 58 466" fill="none" stroke="#fffbd1" stroke-width="2.5"/>
	<path d="M31 450L41 459 47 479 29 491 11 476 13 461Z" fill="#711826" stroke="url(#metal)" stroke-width="4"/>
	<path d="M29 457L40 473 29 485 18 473Z" fill="#dc321d" stroke="#ffc947" stroke-width="2"/>
	<path d="M29 457V473H18Z" fill="#ffed9c"/><path d="M29 473H40L29 485Z" fill="#ff9332"/>
	</g>
	"""
const KEPT_PAIRS=["每张","每轮","每次","手牌","剩余","本轮","纯色","响铃","生命","下轮",
	"打出","回合","额外","起手","护盾","本战","失去","连招","集戳","敌人","破绽","移除",
	"抽牌","剩盾","付费","零费","敌攻","上限","触发","立即","获得","穿盾","相同","牌堆",
	"下击","首张","扣除","刃牌","潮牌","星牌","首次","战技","追斩","摸鱼","出剑","棘甲","洗牌",
	"落笔","弃牌","每筹","同色","铃声","本场","本局","开始","至少","至多","多抽","置顶","三色","虚弱","墨潮","未用"]

func _fit_copy(p,raw:String,field:Rect2,fs:float)->Array:
	# Balance only when whole clauses would force an unnecessarily tiny face.
	# Keep signs, digits and their unit together; prefer a comma to a verb.
	var count=raw.length()
	var ends=PackedFloat32Array([0.0])
	var splits=PackedFloat32Array([0.0])
	var keep="0123456789"
	var punctuation="，。；！、"
	for n in count:
		var ch=raw[n]
		var after=raw[n+1] if n+1<count else ""
		ends.append(ends[n]+p._width(ch,64)/64.0)
		var loss=8.5
		if n+1==count or ch in punctuation:loss=0
		elif after in punctuation or ch in "+×-" or after=="×":loss=1000
		elif ch in keep and after in "0123456789烬棘戳段封伤盾层次轮张点倍筹铃墨锋羽星梦舱能血力颗攻":loss=1000
		elif ch+after in KEPT_PAIRS:loss=46
		elif ch in "得抽打施回留加有至每或和能第失清烧少":loss=14
		elif ch=="则" or after in "每另并再":loss=1.8
		splits.append(loss)
	for span in terms.scan(raw):
		for pos in range(span[0]+1,span[1]):
			splits[pos]=1000.
	var total=ends[count]
	var best=-INF
	var result=[[],0]
	var upper=roundi(fs)
	for lines in range(1,mini(count,6)+1):
		var target=total/lines
		var leading=1.12 if lines>=5 else 1.18
		var max_size=mini(upper,floori(minf(field.size.x/target,field.size.y/(1.0+leading*(lines-1)))))
		if max_size<best or max_size<5:continue
		for size in range(max_size,maxi(4,max_size-5),-1):
			if size<best:break
			var limit=field.size.x/size+.002
			var energy={0:0.0}
			var parents=[]
			for row in lines:
				var remaining=lines-row-1
				var possible={}
				var choice={}
				for start in energy:
					for finish in range(start+1,count+1-remaining):
						var length=ends[finish]-ends[start]
						if length>limit:break
						if total-ends[finish]>remaining*limit or splits[finish]>999:continue
						# The narrowest lines can round one pixel over at print
						# size even when the 64-pixel advance estimate fits.
						if (limit-length)*size<2. and p._width(raw.substr(start,finish-start),size)>field.size.x:continue
						var diff=length-target
						var score=energy[start]+diff*diff*.14+splits[finish]
						if lines>1 and finish==count:
							# The binding comes further into the last line.
							if length>limit*.85:score+=(length-limit*.85)*4.8
							if length<=1.95:score+=14.
						if score<possible.get(finish,INF):
							possible[finish]=score
							choice[finish]=start
				parents.append(choice)
				energy=possible
				if energy.is_empty():break
			if not energy.has(count):continue
			# Keep one more point of type on a crowded fan, even where a
			# larger print would leave room to prefer a clause boundary.
			var penalty=minf(upper*.23,.87*energy[count]/lines)
			if upper<=20:penalty=minf(.94,penalty*.47)
			var value=size-penalty
			if value>best:
				var rows=[]
				var end=count
				for row in range(lines-1,-1,-1):
					var start=parents[row][end]
					rows.push_front(raw.substr(start,end-start))
					end=start
				best=value
				result=[rows,size]
			if value>size-.95:break
	return result

func _print_text(p,raw:String,field:Rect2,fs:float)->void:
	if not p.has_method("_width"):
		p.wrap(field,raw,fs,INK,1)
		return
	# Width changes smoothly as the fan opens. Quantise down to the next
	# pair of pixels to avoid reflowing the same card on every subpixel.
	field.size.x=maxf(4.0,floorf(field.size.x*.5+.001)*2)
	var key=str(p.get("print_type")==true)+"|"+raw+"|"+str(roundi(field.size.x))+"|"+str(roundi(field.size.y))+"|"+str(roundi(fs))
	if not _printed.has(key):
		var entry=_fit_copy(p,raw,field,fs)
		if _printed.size()>1800:_printed.clear()
		_printed[key]=entry
	var result=_printed[key]
	var size=result[1]
	if size<4:
		p.wrap(field,raw,fs,INK,1)
		return
	var leading=size*(1.12 if result[0].size()>=5 else 1.18)
	var y=field.get_center().y-leading*result[0].size()*.5
	# Preserve the printed line breaks. On the 220 × 258 phone stock the
	# optical margin can carry a full-width punctuation mark at the edge.
	var line_box=field
	if p.get("pocket")==true and fs==28. and field.size.x>=194. and field.size.x<=198.:
		line_box=field.grow_individual(4,0,4,0)
	var spans=terms.scan(raw)
	var cursor=0
	var drawing=p.get("ink_run")!=null and not spans.is_empty()
	var saved=p.ink_run if drawing else Callable()
	for line in result[0]:
		if drawing:p.ink_run=terms.record.bind(spans,cursor,_paper_id,_paper_rect)
		p.txt(Rect2(line_box.position.x,y,line_box.size.x,leading),line,size,INK,1)
		if drawing:p.ink_run=saved
		cursor+=line.length()
		y+=leading

func _diamond(p, at: Vector2, radius: float, c: Color, stretch: float = 1.0) -> void:
	var shift = Vector2(0, radius * stretch)
	var side = Vector2(radius, 0)
	p.poly(PackedVector2Array([at - shift, at + side, at + shift, at - side]), c)

func _star(p, at: Vector2, radius: float, c: Color) -> void:
	if radius<1.0:return
	var r = radius
	p.poly(PackedVector2Array([
		at + Vector2(0, -r), at + Vector2(r * 0.18, -r * 0.2),
		at + Vector2(r * 0.83, 0), at + Vector2(r * 0.18, r * 0.2),
		at + Vector2(0, r), at + Vector2(-r * 0.18, r * 0.2),
		at + Vector2(-r * 0.83, 0), at + Vector2(-r * 0.18, -r * 0.2)
	]), c)

func _emblem(p, hero: int, at: Vector2, r: float, metal: Color, base: Color, flip: float) -> void:
	var width = maxf(1.1, r * 0.16)
	match hero:
		0: # Three swift feathers, curling away from the name.
			for i in 3:
				var a = at + Vector2(r * flip * (0.76 - i * 0.16), r * (0.32 + i * 0.29))
				p.poly(PackedVector2Array([
					a,
					a + Vector2(flip * r * (i * 0.34 - 1.86), r * (i * 0.22 - 1.18)),
					a + Vector2(flip * r * (i * 0.27 - 0.98), r * (i * 0.19 - 0.37))
				]), metal)
		1: # Eight handles of a brass ship's wheel.
			p.draw_arc(at, r * 0.65, 0, TAU, 20, metal, width, true)
			for i in 4:
				var spoke = Vector2.from_angle(float(i) * PI * 0.25) * r
				p.line(at - spoke, at + spoke, metal, width * 0.8)
			p.dot(at, r * 0.27, metal)
			p.dot(at, r * 0.12, base)
		2: # A tiny crown jelly with bioluminescent tentacles.
			var bell = PackedVector2Array()
			for i in 11:
				bell.append(at + Vector2.from_angle(PI + PI * i / 10.0) * r * 0.9)
			p.poly(bell, metal)
			for i in [-1, 0, 1]:
				var top = at + Vector2(r * 0.48 * i, r * 0.17)
				var tip = top + Vector2(i * r * 0.2, r * (0.75 if i == 0 else 0.48))
				p.line(top, tip, metal, width)
				p.dot(tip, width * 0.72, metal)
			_star(p, at - Vector2(0, r * 0.43), r * 0.34, base)
		3: # A paw print with four separate toes.
			p.dot(at + Vector2(-0.28, 0.41) * r, r * 0.38, metal)
			p.dot(at + Vector2(0.28, 0.41) * r, r * 0.38, metal)
			p.dot(at + Vector2(0, 0.16) * r, r * 0.42, metal)
			for i in [-1.5, -0.5, 0.5, 1.5]:
				p.dot(at + Vector2(i * 0.5, -0.90 + absf(i) * 0.34) * r, r * 0.216, metal)

func _corner(p, at: Vector2, dir: Vector2, size: float, hero: int, metal: Color, ink: Color) -> void:
	var a = Vector2(size * dir.x, 0)
	var b = Vector2(0, size * dir.y)
	match hero:
		0:
			p.poly(PackedVector2Array([at, at + a * 1.25, at + a * 0.27 + b * 0.24, at + b]), metal)
			p.line(at + b * 0.73, at + a * 0.83, metal, maxf(0.9, size * 0.09))
		1:
			p.poly(PackedVector2Array([at, at + a * 1.33, at + a * 0.29 + b * 0.78, at + b * 0.85]), metal)
			p.dot(at + a * 0.31 + b * 0.28, size * 0.19, ink)
			p.dot(at + a * 0.28 + b * 0.23, size * 0.075, metal)
		2:
			_star(p, at + (a + b) * 0.45, size * 0.7, metal)
			p.dot(at + a * 1.15 + b * 0.2, size * 0.11, metal)
			p.dot(at + a * 0.2 + b * 1.15, size * 0.11, metal)
		3:
			for i in 3:
				var shift = i * 0.32
				p.poly(PackedVector2Array([at + a * shift, at + a * (0.25 + shift), at + a * 0.06 + b * (0.57 + shift)]), metal)

func _cost(p,center:Vector2,radius:float,cost:int,hero:int)->void:
	var side=Vector2(radius,radius)
	_stock.apply(p,Rect2(center-side,side*2),hero,"badges")
	p.txt(Rect2(center-side,side*2),str(cost),radius*1.23,JADE if cost==0 else CREAM,1,true)

func stamp(p,center:Vector2,r:float,suit:int)->void:
	var side=Vector2(r,r)
	_impression(p,Rect2(center-side,side*2),"seal",suit)
	p.txt(Rect2(center-side-Vector2(0,r*.02),side*2),SUIT_NAMES[suit],r*1.00,Color.WHITE,1,true)

func _die(p,center:Vector2,size:float,kind:String,tint:Color)->void:
	var r=size*.49
	var edge=maxf(1.,size*.066)
	if kind=="能力":
		var circle=r*.93
		p.draw_arc(center,circle,0,TAU,21,tint,edge,true)
		_star(p,center,r*.72,tint)
	else:
		# A single pierced lozenge, like the stops on the map's scale.
		_diamond(p,center,r*.63,tint,1.25)
		_diamond(p,center,r*.28,Color("3e2432"),1.26)

func _imprint(p,r:Rect2,hero:int,kind:String,unit:float)->void:
	# The two binding shoulders carry the quality. One engraved seal and the
	# card's use stay centred and have identical metrics on every stock.
	var f=23. if p.get("pocket")==true and absf(r.size.x-220.)<.1 else minf(r.size.y*.67,unit*.10)
	var mid=r.get_center()-Vector2(0,r.size.y*.033)
	var gold=Color(PLATES[hero][2]).lerp(CREAM,.42)
	var dye=Color("ffe5aa") if kind=="能力" else gold
	var backing=Color(PLATES[hero][0]).darkened(.32)
	var span=Vector2(f*2.,r.size.y*.368)
	p.draw_rect(Rect2(mid-span,span*2),Color(backing,.42))
	for side in [-1.,1.]:
		var direction=Vector2(side,0)
		p.line(mid+direction*f*1.95,mid+direction*f*2.98,Color(gold,.52),maxf(.85,f*.043))
		p.dot(mid+direction*f*1.92,maxf(1.,f*.068),gold)
	_die(p,mid-Vector2(f*1.09,0),f*.93,kind,dye)
	p.txt(Rect2(mid-Vector2(f*.43,r.size.y*.47),Vector2(f*2.13,r.size.y*.94)),kind,f,dye,1)

func _paper(p,r:Rect2,hero:int,paper:Color,ink:Color,metal:Color,unit:float)->void:
	_stock.apply(p,r,hero,"field")
	# The blind mark is stamped into the surface, behind the rules text.
	var d=minf(r.size.y*.33,unit*.172)
	var center=r.get_center()
	var opacity=[.043,.060,.06,.054][hero]
	_emblem(p,hero,center,d*.81,Color(ink,opacity),Color(paper,.13),1)
	if hero==1:
		p.draw_arc(center,d,0,TAU,36,Color(ink,.045),maxf(1,d*.05),true)
		p.draw_arc(center,d*.86,0,TAU,36,Color(metal,.09),maxf(1,d*.08),true)

func _trim(p, r: Rect2, hero: int, metal: Color, rank: int, unit: float) -> void:
	# Gilded inlays above the illustration instead of extra counters.
	var middle = Vector2(r.get_center().x, r.position.y)
	var cut = unit*.028
	var albedo = .86 if rank>=2 else .55
	var shine = Color(metal,albedo)
	var span = minf(r.size.x*.205,unit*.23)
	for dir in [-1,1]:
		var point = middle + Vector2(dir*span,0)
		var wing = point + Vector2(-dir*span*.63,cut*.82)
		p.poly(PackedVector2Array([middle,point,wing]),shine)
	if hero==0:
		_diamond(p,middle+Vector2(0,cut*.48),cut*.67,metal,1.94)
	elif hero==1:
		for index in [-1,0,1]:
			var at = middle+Vector2(index*cut*1.66,cut*.23)
			p.dot(at,cut*(.82 if index==0 else .56),metal)
			p.dot(at,cut*(.48 if index==0 else .25),INK)
	elif hero==2:
		_star(p,middle + Vector2(0,cut*.65),cut*1.78,metal)
	else:
		for dir in [-1,1]:
			var ear = middle+Vector2(dir*cut*1.40,cut*.06)
			p.poly(PackedVector2Array([ear-Vector2(cut,0),ear+Vector2(cut,0),ear+Vector2(-dir*cut*.32,cut*1.56)]),metal)

func paint_hand(p,id:String,r:Rect2,index:int,selected:bool=false,dimmed:bool=false,hovered:bool=false):
	# The index belongs to this physical copy. Never infer the mark from
	# the name of a card or attach it to the outgoing/discard animation.
	var state=p.fight.s
	var locked=state.get("sealed",-1)==index
	var fire=hazards.fire_state(p.fight,index)
	var clasp=p.board.sheets.clasp
	if locked or fire or clasp.get("slot",-1)==index:
		_marks={"locked":locked,"fire":fire,"clasp":clasp if clasp.get("slot",-1)==index else {}}
	paint(p,id,r,selected,dimmed,hovered)
	_marks={}

func paint(p, id: String, r: Rect2, selected: bool = false, dimmed: bool = false, hovered: bool = false) -> void:
	var card = p.book.card(id)
	terms.begin()
	_paper_id=id
	_paper_rect=r
	if id=="wet":
		hazards.wet(p,self,r,card,selected or hovered)
		return
	var hero = int(card.hero)
	var rank = int(card.rank)
	var power = card.get("kind","card")=="power"
	var kind="能力" if power else "行动"
	var plate = PLATES[hero]
	var ink = Color(plate[0])
	var band = Color(plate[1])
	var metal = Color(plate[2])
	var paper = Color(plate[3])
	var accent = Color(plate[4])
	var rarity = Color(RANK_METALS[rank])
	var w = r.size.x
	var h = r.size.y
	var x = r.position.x
	var y = r.position.y
	var unit = minf(w, h * 0.76)
	var corner = unit * 0.066
	var trim = maxf(1.35, unit * (0.016 if rank >= 2 else 0.013))
	var inset = unit * 0.038
	var border = metal if rank < 2 else rarity
	var flash = Color("#ffe099") if selected else accent
	var bright = selected or hovered
	var moving = p.get("_motion") != false
	var aw = w - 2.0 * inset
	var compact = w > h * 0.81
	var small=p.get("pocket")==true and absf(w-220.)<.1 and absf(h-258.)<.1
	var ribbon_top = y + h * (.306 if small else (0.380 if compact else 0.422))
	var ribbon_h = minf(h * 0.159, w * 0.208)
	var body_top = ribbon_top + ribbon_h
	var foot_h = 28. if small else minf(unit * 0.153, h * 0.108)
	var foot_top = r.end.y - foot_h
	var art_box = Rect2(x + inset, y + inset, aw, ribbon_top - y - inset)
	_marked_art=Rect2(x+.55,art_box.position.y,w-1.10,art_box.size.y-2.)
	p.box(Rect2(r.position + Vector2(0, unit * 0.026), r.size), Color(0, 0.012, 0.032, .09 if hero==2 else .50), Color.TRANSPARENT, corner)
	if bright:
		var pulse = 0.45 + 0.17 * sin(float(p.t) * 4.0) if moving else 0.5
		p.box(r.grow(unit * 0.036), Color(flash, pulse * 0.44), Color(flash, pulse * 0.44), corner + 4, trim)
		p.box(r.grow(unit * 0.016), Color.TRANSPARENT, flash, corner + 2, trim * 1.60)
	p.box(r, _stock.BASES[hero], border, corner, trim)
	_stock.apply(p,r,hero,"shell")
	p.box(r.grow(-unit * 0.019), Color.TRANSPARENT, Color(metal, 0.72), corner * 0.72, maxf(0.8, unit * 0.0055))
	p.card_art(art_box, hero, int(card.art))
	if rank==4 and moving:_tales.paint(p,art_box,hero,int(card.art),p.t)
	if rank<2:
		_trim(p, art_box, hero, border, rank, unit)
	# Plate corners overlap the image; the cut and the imprint are class clues.
	for dir_x in [-1.0, 1.0]:
		var edge = x + inset if dir_x > 0 else r.end.x - inset
		if int(card.art)<52:
			_corner(p, Vector2(edge, ribbon_top), Vector2(dir_x, -1), unit * 0.11, hero, metal, ink)
		var where = Vector2(edge, foot_top)
		p.line(where, where + Vector2(0, -unit * 0.12), metal, trim * 0.68)
	var field = Rect2(x + inset, body_top, aw, foot_top - body_top)
	if hero==2 and w<224:
		p.draw_rect(field.grow_individual(-inset,0,-inset,0),Color("#ab91d879"))
	_paper(p, field, hero, paper, band, metal, unit)
	_stock.glint(p,r,field,hero,moving,bright)
	p.line(field.position + Vector2(0, 1), field.position + Vector2(aw, 1), Color(ink, 0.35), trim)
	_impression(p,r.grow_individual(w*8/328,h*18/474,w*8/328,h*8/474),"binding",rank)
	if not _marks.is_empty():hazards.mark(p,_marked_art,_marks.locked,_marks.fire,_marks.clasp)
	_stock.apply(p,Rect2(x-inset*.32,ribbon_top-ribbon_h*.20,w+inset*.64,ribbon_h*1.57),hero,"ribbon")
	p.txt(Rect2(x + w * 0.186, ribbon_top, w * 0.628, ribbon_h), card.name, 30. if small else minf(ribbon_h * 0.65, w * 0.124), JADE if id.ends_with("+") else CREAM, 1, true)
	var body_font = minf(w * 0.104, h * (0.095 if compact else 0.08))
	if card.text.length() < 12:
		body_font = minf(w * 0.12, h * (0.115 if compact else 0.086))
	if small:
		_print_text(p,card.text,field.grow_individual(-4,-2,-4,-3),28.)
	else:
		_print_text(p,card.text,field.grow_individual(-inset*1.02,-unit*.031,-inset*1.02,-unit*.036),body_font)
	var footer=Rect2(x,foot_top-1,w,foot_h)
	_imprint(p,footer,hero,kind,unit)
	var cost_r = minf(w * 0.124, h * 0.108)
	_cost(p, Vector2(x + cost_r * 1.044, y + cost_r * 1.048), cost_r, int(card.cost), hero)
	stamp(p, Vector2(r.end.x - cost_r * 1.04, y + cost_r * 1.054), cost_r * 1.02, int(card.suit))
	if dimmed:
		p.box(r.grow(-trim), Color(0.02,0.04,0.09,0.32), Color.TRANSPARENT, corner)
