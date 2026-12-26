extends RefCounted
## Four stocks made by the couriers' workshops. Every texture is a small
## cached press plate. There is no art asset lookup in this script.
const OX="#482327"
const ST="#e7e9ed"
const EDGE="#fff6ce"
const DARK="#2a1a2b"
const COP="#985336"
const PATINA="#41887d"
const IVORY="#ffedc8"
const SPARK="#fffefa"
const PINK="#ff9c99"
const LILAC="#ddc4ff"
const TWILIGHT="#3b225f"
const ALLOY="url(#alloy)"
const STEEL="url(#steel)"
const GILT="url(#gilt)"
const CARMINE="url(#carmine)"
const TEAK="url(#teak)"
const JADE="url(#jade)"
const GLASS="url(#glass)"
const FROST="url(#frost)"
const WOOL="url(#wool)"
const THREAD="url(#thread)"
const BASES=[Color("411624"),Color("301d20"),Color("2c174d38"),Color("6d321d")]
var _plates={}

func _path(d:String,fill:String,stroke:String="",width:float=1.0,alpha:float=1.0)->String:
	var ink=' stroke="%s" stroke-width="%.2f"'%[stroke,width] if stroke!="" else ''
	var opacity=' opacity="%.3f"'%alpha if alpha<.999 else ''
	return '<path d="%s" fill="%s"%s%s/>'%[d,fill,ink,opacity]

func _line(d:String,c:String,w:float=1.0,a:float=1.0)->String:
	return _path(d,"none",c,w,a)

func _disk(x:float,y:float,r:float,c:String,e:String="",w:float=1.0,a:float=1.0)->String:
	var ink=' stroke="%s" stroke-width="%.2f"'%[e,w] if e!="" else ''
	return '<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" opacity="%.3f"%s/>'%[x,y,r,c,a,ink]

func _at(fig:String,x:float,y:float,angle:float=0,k:float=1)->String:
	return '<g transform="translate(%.2f,%.2f) rotate(%.2f) scale(%.3f)">%s</g>'%[x,y,angle,k,fig]

func _twin(s:String,w:int)->String:
	return s+'<g transform="translate(%d,0) scale(-1,1)">'%w+s+'</g>'

func _ramp(id:String,colors:Array,x:float=0,y:float=1)->String:
	var s='<linearGradient id="%s" x2="%.2f" y2="%.2f">'%[id,x,y]
	for i in colors.size():
		var c=str(colors[i])
		s+='<stop offset="%.4f" stop-color="#%s"/>'%[float(i)/(colors.size()-1),c]
	return s+'</linearGradient>'

func _gradients(hero:int)->String:
	var lib=_ramp("gilt",["a5682b","ffda7f","fff9d4","ca7422","782e1c","f0a734","ffe98f","965627"],.38,.84)
	match hero:
		0:
			lib+=_ramp("steel",["363443","99858a","fff9e1","fefbf3","8d8189","595767","d5b394","fff8d2","817277","474255"],.68,.62)
			lib+=_ramp("carmine",["fd7e2f","df4121","9f211c","701326","922420","fa6233"],.08,1)
			lib+=_ramp("ivory",["c19778","f5e0c3","fff9e7","eadbcb","fff4d7","fffbe5","e6d7c4","c29173"],.89,.21)
		1:
			lib+=_ramp("alloy",["69503a","a47d45","f0be76","fff2b4","a0592e","6d3c29","317060","528778","aa692f","ddae69","734428"],.33,.86)
			lib+=_ramp("teak",["38201c","8c4326","744122","4c2418","8b5031","52281b","301f20"],.03,.97)
			lib+=_ramp("jade",["749e83","235b54","15393e","15292e","16423f","679170"],.02,1)
			lib+=_ramp("vellum",["bd8753","e6c994","ffe8b2","fff1cd","f0d7a7","d3ab6a","a06737"],.08,1)
		2:
			lib+=_ramp("glass",["8042e8","decafa","a189f9","65509e","6058ca","bb91ea","8cecfe","f5e0fc","874fcf"],.6,.73)
			lib+=_ramp("frost",["8ab3f9","e2cbff","f9ddff","c8b2fb","d6efff","f5e4ff","d6b3ff","af79f7"],.81,.2)
			lib+=_ramp("dusk",["cb7cff","764aba","412673","281f56","594599","8abdff"],.04,.98)
		3:
			lib+=_ramp("thread",["ffe38e","ffd19a","ffcca3","fff1cb","ffd7a9","eaa66c","d87d55"],.07,1)
			lib+=_ramp("wool",["fab345","de6629","b64923","912e16","aa401e","e07539","fbb54d"],.07,.96)
			lib+=_ramp("bell",["f78622","ffbf26","fff4ab","ffe67b","f29911","b45624"],.46,.72)
	return '<defs>'+lib+'</defs>'

func _bolt(r:float=1.0)->String:
	var s=_disk(0,0,8.6,"#332322",COP,1.2)+_disk(0,-.7,6.8,ALLOY,"#533729",.85)
	s+=_line("M-5-3Q-2-8 4-4",EDGE,1.75)+_line("M-3 2L3-2",DARK,2)
	return _at(s,0,0,0,r)

func _tuft()->String:
	var s=_path("M-25 9Q-32-10-27-24Q-26-30-18-26L-1-16Q12-22 23-22Q31-19 25 5Q23 18 9 21L-14 20Q-22 17-25 9Z","#f69841",DARK,2)
	s+=_path("M-23-12Q-25-22-20-21L-6-12Q-16-13-23-6ZM13-11L22-16 21-5Z",PINK)
	s+=_path("M-22 3Q-12-6-2-3Q9-5 20 1L14 11Q8 19-11 17Z",IVORY)
	s+=_line("M-17-1L-13 1-8-1M6-1L10 2 15-2M-4 5Q-2 9 1 6Q3 10 6 6",OX,2.1)
	s+=_disk(-15,7,2.6,PINK)+_disk(13,7,2.6,PINK)
	s+=_path("M-3 2H3L0 6Z","#d44228")
	s+=_line("M-8-15L-5-10M-1-16L0-10M7-15L6-10",COP,3)
	return s

func _paw()->String:
	var s=_path("M-12 8Q-11 2-6-1Q0-8 7-1Q18 7 11 12Q6 15 0 11Q-14 15-12 8Z","#ff987c",OX,1.9)
	for pt in [Vector2(-13,-4),Vector2(-5,-10),Vector2(5,-10),Vector2(13,-4)]:
		s+=_disk(pt.x,pt.y,4.3,PINK,OX,1.5)
	return s

func _bell()->String:
	var s=_disk(0,-10,4.1,"#ed9932",OX,2.25)
	s+=_disk(0,1,13,"url(#bell)",OX,2.7)
	s+=_path("M-14 0Q-19-5-13-5Q0-2 13-5Q18-4 14 0Q0 2-14 0Z",EDGE,COP,1.5)
	s+=_disk(0,7,3,OX)+_line("M0 7V14",OX,2.25)
	s+=_line("M-8 3L-6 6",SPARK,2.7)
	return s

func _drop()->String:
	var s=_path("M0-20C-2-9-13-3-11 4A11 11 0 1 0 11 4C12-3 2-9 0-20Z",GLASS,TWILIGHT,2.4)
	s+=_line("M-5-4Q-12 5-4 10",SPARK,2.2)
	s+=_disk(2,7,4.5,"#beffff","",1,.64)
	return s

func _feather()->String:
	var path="M-1 21Q9 11 13 4L8 5 16-2 14-6 9-5Q14-10 10-24Q4-14-5-13Q-9-6-8 4L-5 1Q-9 11-1 21Z"
	var s=_path(path,GILT,OX,2.3)
	s+=_line("M-5 22Q5 3 9-17",EDGE,2.2)+_line("M1 7L10-1M4-1L-2-9",COP,1.6)
	return s

func _grain(width:int,height:int,seed_value:int,count:int,inks:Array,opacity:float,slope:float=0.0)->String:
	var s=""
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	for j in count:
		var x=rng.randf_range(-22,width)
		var y=rng.randf_range(-9,height)
		var dx=rng.randf_range(4,width*.29)
		var dy=dx*slope+rng.randf_range(-1.5,1.5)
		s+=_line("M%.1f %.1fl%.1f %.1f"%[x,y,dx,dy],inks[j%inks.size()],rng.randf_range(.36,1.42),opacity*rng.randf_range(.24,1))
	return s

func _timber(width:int,height:int)->String:
	var s=""
	var rng=RandomNumberGenerator.new()
	rng.seed=103+height
	for j in 42:
		var y=rng.randf_range(0,height)
		var x=rng.randf_range(-44,width-50)
		var lean=rng.randf_range(-4.8,4.8)
		var path="M%.2f %.2fq12 %.1f 31 0t35 1t46 1t62-1"%[x,y,lean]
		s+=_line(path,IVORY if j%4==0 else "#250f11",.54+.5*(j%3),.19 if j%4==0 else .35)
	for j in 4:
		var x=rng.randf_range(7,width-12)
		var y=rng.randf_range(2,height-2)
		s+=_at(_line("M-42 1Q-22-1-11-4Q-5-7 6-3Q15-1 38 1M-22 3Q-8 1 5 3T31 4M-11 0Q0-4 10 0Q0 3-11 0Z","#321821",1.4,.58),x,y)
	return s

func _cloth(width:int,height:int)->String:
	var s=""
	for i in range(-height,width+height,9):
		s+=_line("M%d 0l%d %d"%[i,height*.88,height],SPARK,.9,.21)
		s+=_line("M%d 0l%d %d"%[i,-height*.83,height],"#ba5f38",.8,.15)
	for i in range(-22,width+40,70):
		s+=_line("M%d 0v%d"%[i,height],"#db713f",10,.092)
	for i in range(8,height,51):
		s+=_line("M0 %dh%d"%[i,width],"#ff9261",9,.12)
	return s

func _stitches(start:Vector2,end:Vector2,pitch:float,color:String,thickness:float=2)->String:
	var n=maxi(1,roundi(start.distance_to(end)/pitch))
	var d=""
	for i in n:
		var a=start.lerp(end,(i+.15)/n)
		var b=start.lerp(end,(i+.81)/n)
		d+="M%.1f %.1fL%.1f %.1f"%[a.x,a.y,b.x,b.y]
	return _line(d,color,thickness,.95)

func _filigree()->String:
	return _line("M4 76V31Q10 16 31 12Q21 17 19 26Q19 35 27 33Q33 31 32 25M8 62Q18 59 18 46Q11 33 5 42M5 48Q9 42 13 47M16 17Q18 8 30 6H117",COP,2.4,.67)+_line("M4 67Q28 64 23 43Q19 35 14 32Q10 19 25 16",EDGE,1.3,.98)+_path("M13 35L14 16 6 21Z M23 12L29 4 51 6Z",GILT)

func _field(hero:int)->String:
	var s=""
	match hero:
		0:
			s+=_path("M0 0H380V160H0Z","url(#ivory)")
			s+=_path("M28 160L181 0H220L61 160ZM88 160L235 0H258L100 160ZM228 160L366 0H380V54L288 160Z",SPARK,"",1,.27)
			s+=_grain(380,160,852,154,[OX,SPARK,"#986646",SPARK],.13,-.046)
			s+=_grain(380,160,956,23,[OX,SPARK],.17,-.95)
			var corner=_filigree()
			var skirt=_path("M0 160V111L11 131 7 140 19 147 44 149 57 160Z",STEEL,OX,1.4)
			skirt+=_path("M0 160V125L13 149 44 160Z",CARMINE,GILT,1.6)
			s+=_twin(corner+skirt,380)
			s+=_line("M46 157H334",COP,1.7,.65)
			s+=_line("M64 154H316",SPARK,1.6,.93)
		1:
			s+=_path("M0 0H380V160H0Z",TEAK)
			s+=_timber(380,160)
			s+=_path("M13 7L361 5 371 17 369 142 354 154 25 155 11 145 8 25Z","url(#vellum)","#351b1a",3.0)
			s+=_path("M18 11L361 9 365 145 352 150 28 151 14 142Z","#fff8df","",1,.54)
			s+=_grain(380,154,1968,107,["#795730",EDGE,PATINA],.13,.005)
			var corner=_path("M0 6L31 5Q18 19 13 42L6 49V109L14 129Q25 149 57 159H0Z",ALLOY,"#472626",2)
			corner+=_line("M4 103V53M2 123Q17 148 33 151",EDGE,1.5,.85)
			corner+=_path("M7 123L11 141 24 145 18 149 7 142ZM3 29L15 11 6 15Z",PATINA,"",1,.82)
			corner+=_at(_bolt(.81),10,145,-18)+_at(_bolt(.64),8,22,16)
			s+=_twin(corner,380)
			s+=_line("M29 149H139M241 149H352",COP,1.15,.48)
		2:
			# Opacity is carried in the facets themselves. The backing plate
			# and the printed vellum remain separate, so scenery shows through.
			s+=_path("M0 0H380V160H0Z",FROST,"",1,.49)
			s+=_path("M15 12H367L371 131 349 155 35 154 8 134Z","#f6ecff","",1,.47)
			s+=_path("M0 114Q101 147 212 116T380 73V160H0Z","#f3fbff","",1,.18)
			s+=_path("M26 160L206 0H226L42 160ZM61 160L248 0H274L92 160ZM259 160L380 31V44L273 160Z",SPARK,"",1,.23)
			s+=_path("M0 134Q95 102 200 136Q313 155 380 74",SPARK,"",1,.18)
			var facet=_path("M0 160V0H17L6 106 29 141 83 160Z",GLASS,"#edebff",1.45,.79)
			facet+=_path("M1 29L19 91 7 106ZM1 134L41 156 12 147ZM9 108L12 129 28 141Z",SPARK,"",1,.81)
			facet+=_line("M0 87L7 109 29 141 88 158",SPARK,1.2)
			facet+=_line("M6 21Q24 58 7 88",SPARK,2.0,.70)
			for n in 3:
				facet+=_disk(11+n*7,120+n*10,3.7-n*.59,SPARK,"#b494cd",.8,.9)
			s+=_twin(facet,380)
			s+=_line("M44 151Q93 160 149 152T265 155T350 141",SPARK,1.7,.87)
		3:
			s+=_path("M0 0H380V160H0Z",THREAD)
			s+=_cloth(380,160)
			s+=_path("M6 26Q10 7 35 8Q192 20 351 5Q373 4 374 34L372 137Q371 155 345 155Q259 145 39 154Q9 154 7 135Z","#fff4d8","#bd623b",1.8,.81)
			var patch=_path("M0 115Q24 108 39 128Q52 147 49 159H0Z","#e96732","#8b3528",2)
			patch+=_line("M0 122Q23 116 38 144L39 157","#ffed9f",2.5)
			patch+=_at(_paw(),19,141,-18,.8)
			patch=_at(patch,0,64,0,.60)
			patch+=_stitches(Vector2(13,14),Vector2(13,128),12,"#e59f6f",2.4)
			s+=_twin(patch,380)
			s+=_stitches(Vector2(52,149),Vector2(328,149),13,"#dd8452",2.1)
			s+=_grain(380,160,51,75,["#d98742",SPARK],.10,.011)
	return s

func _ribbon(hero:int)->String:
	var s=""
	match hero:
		0:
			s+=_path("M4 1L51 14 79 5H260L286 14 334 1 319 34 336 66 275 51 249 62H87L69 51 2 67 19 34Z",STEEL,DARK,3)
			s+=_path("M18 10L57 19 98 9H241L284 18 320 10 308 35 324 54 277 46 250 56H88L66 46 17 57 29 35Z",CARMINE,EDGE,2.3)
			s+=_path("M54 16Q171 4 284 16L272 35 285 52Q179 43 53 52L68 34Z","#922124",GILT,2.3,.88)
			s+=_line("M63 18L149 14M176 14L258 17M66 49L132 47",EDGE,1.25,.83)
			s+=_at(_grain(207,34,90,73,[EDGE,DARK],.16,-.07),67,17)
			var side=_path("M7 3Q40 11 62 28L43 30 58 52 18 41 28 28Z",GILT,OX,2.2)
			side+=_path("M9 12L43 28 30 26ZM30 33L49 45 28 40Z",EDGE)
			side+=_at(_feather(),43,34,18,.84)
			side+=_disk(43,34,5,"#cb2419",EDGE,2.0)
			s+=_twin(side,338)
		1:
			s+=_path("M1 6L26 1 161 7 301 3 337 11 329 60 264 58 235 61 101 60 7 64Z",TEAK,DARK,3.2)
			s+=_at(_timber(315,49),9,9)
			s+=_path("M14 14L58 9 75 6H264L289 13 326 14 315 34 326 53 289 51 263 59H68L52 53 14 54 21 33Z",ALLOY,OX,2.9)
			s+=_path("M38 21L73 10H262L301 22 300 51 267 55H68L32 45Z",JADE,"#f3cf89",1.8)
			s+=_path("M52 21L74 15 99 14 91 17 110 19 64 19 50 26ZM229 51L247 48 275 43 267 51Z",PATINA,"",1,.59)
			s+=_line("M68 16H263M68 50H265","#dab472",1.05,.73)
			var side=_path("M19 7L42 6 60 23 55 33 66 44 44 62 18 59 10 47 23 33 10 22Z",ALLOY,"#301c1d",2.5)
			side+=_path("M15 12L20 15 35 11 39 20 24 26 18 22ZM42 53L48 39 58 47Z","#3c9c89","",1,.66)
			side+=_disk(36,34,15,JADE,IVORY,2.1)
			side+=_line("M36 22V45M29 30H44M24 34Q30 46 36 44Q42 45 47 34",EDGE,2.75)
			side+=_at(_bolt(.73),18,15,15)+_at(_bolt(.71),19,54,-14)
			s+=_twin(side,338)
		2:
			s+=_path("M4 4Q70 19 113 9Q170-8 222 8Q285 18 335 3L318 35 336 64 291 53 272 65 241 54Q161 69 85 53L59 65 45 55 4 67 19 34Z",GLASS,TWILIGHT,2.2,.95)
			s+=_path("M15 12Q77 23 114 13Q170-1 224 13Q262 24 322 12L305 35 321 55 291 49Q229 53 168 58Q91 52 48 51L16 56 30 36Z","url(#dusk)","#f9e9ff",1.65,.93)
			s+=_path("M49 20Q172 6 289 20L279 46Q194 59 56 46Z","#36205f","",1,.48)
			s+=_line("M57 21Q159 8 279 21M59 47Q162 60 274 48","#e0c9ff",1.1,.82)
			var side=_path("M4 5L49 19 57 33 27 52 9 64 32 33Z",GLASS,"#ffe5ff",1.25,.84)
			side+=_path("M7 8L49 19 33 33ZM15 58L37 35 48 40Z","#efffff","",1,.77)
			side+=_disk(41,36,14.2,TWILIGHT,LILAC,1.6)
			side+=_at(_drop(),40,35,14,.81)
			side+=_line("M21 45Q9 66 33 61M55 38Q50 57 68 60",LILAC,1.35)
			side+=_disk(32,61,4.1,FROST,SPARK,1.2)+_disk(69,60,2.2,SPARK)
			s+=_twin(side,338)
		3:
			s+=_path("M6 14Q-1 2 31 4Q161 13 296 4Q336 1 335 20L330 31Q349 68 304 61L71 64Q5 73 3 55Q9 45 5 30Z",THREAD,OX,2.8)
			s+=_path("M11 22Q12 11 36 9L306 10Q336 12 330 31L329 46Q331 63 299 58Q177 69 31 59Q10 61 10 49Z",WOOL,"#ba5128",2.1)
			s+=_at(_cloth(250,41),43,12)
			s+=_stitches(Vector2(54,15),Vector2(285,15),10,IVORY,1.7)
			s+=_stitches(Vector2(54,54),Vector2(285,54),9,IVORY,1.7)
			s+=_at(_tuft(),39,32,-9,.91)
			s+=_line("M16 31L2 25M16 35L1 36M18 39L6 44",IVORY,2.6)
			var knot=_path("M0 0Q-26-22-24-1Q-23 13 0 3Q23 15 24-2Q22-21 0 0Z","#d83b31",OX,2.7)
			knot+=_line("M-2 1L-15-4M4 1L15-3","#ffbb67",2.3)
			knot+=_disk(0,0,5,"#ff9160",OX,2.1)
			s+=_at(knot,301,23,9,1.02)+_at(_bell(),298,45,12,1.27)
	return s

func _dial(hero:int)->String:
	var s=""
	match hero:
		0:
			var mask="M4 14L39 13 64 2 92 14 124 5 115 38 125 65 114 93 119 120 82 114 62 125 32 115 5 121 13 91 3 66 14 35Z"
			s+=_path(mask,STEEL,DARK,4)
			s+=_disk(64,64,54,CARMINE,EDGE,2.7)+_disk(64,64,46,"#4b1420",GILT,5)
			s+=_line("M27 53Q31 24 63 25M103 68Q98 97 77 101",EDGE,2.4)
			s+=_twin(_at(_feather(),20,92,-25,.96),128)
			s+=_path("M64 3L74 13 64 26 53 13Z","#f9270a",EDGE,2)
		1:
			s+=_disk(64,64,56,TEAK,"#211826",5)
			for i in 8:
				s+=_at(_path("M-7-48L-10-60 8-61 7-46Z",ALLOY,DARK,2.5),64,64,i*45+15)
			s+=_disk(64,64,54,ALLOY,DARK,3.1)+_disk(64,64,43,JADE,GILT,3.8)
			for i in 8:
				var at=Vector2(64,64)+Vector2.from_angle(i*TAU/8.0+.26)*49
				s+=_at(_bolt(.66),at.x,at.y,i*30)
			s+=_line("M29 57Q35 26 69 29",IVORY,2.35,.8)
		2:
			s+=_path("M64 1Q85 12 122 5L114 42 126 67 107 86 103 114 83 110 63 127 41 111 17 116 21 88 2 70 13 38 4 10Q35 15 64 1Z",GLASS,TWILIGHT,3.8)
			s+=_disk(64,64,54,FROST,SPARK,2.4)
			s+=_disk(64,64,48,"url(#dusk)",GLASS,4)
			s+=_path("M23 66Q27 16 82 29Q102 37 98 57Z",SPARK,"",1,.13)
			s+=_line("M27 57Q32 31 61 28",SPARK,3,.8)
			s+=_at(_drop(),64,109,0,.91)
			s+=_disk(20,84,5,SPARK)+_disk(105,39,5,"#b9faff")
		3:
			s+=_path("M10 49Q-2-32 44 19Q64 13 86 20Q134-31 118 54Q145 120 63 124Q-13 118 10 49Z",THREAD,OX,4)
			s+=_twin(_path("M17 34L15 11 36 24Z",PINK,"#c44931",2.2),128)
			s+=_disk(64,67,49,WOOL,DARK,3)+_disk(64,67,42,"#6b291e",IVORY,1.9)
			for i in 16:
				var a=Vector2(64,67)+Vector2.from_angle(i*TAU/16)*46
				s+=_at(_line("M-3 0H3",IVORY,2.4),a.x,a.y,i*22.5+90)
			s+=_twin(_line("M15 69L3 63M15 73L4 78",IVORY,4),128)
			s+=_at(_paw(),65,110,-3,.90)
	return s

func _shell(hero:int)->String:
	# The art and text panels are inserted over this plate, leaving the
	# edges and the area behind the quality imprint visible.
	var s=""
	match hero:
		0:
			s+=_path("M20 2H308L326 22V452L306 472H22L2 450V22Z",STEEL,OX,2.5)
			s+=_path("M12 9H315V445L293 467H33L11 445Z","#5a1826",GILT,3)
			s+=_path("M47 423L93 439 242 438 297 419 274 468H44Z",CARMINE,GILT,1.5)
			s+=_at(_grain(203,24,20,52,[EDGE,"#62242c"],.28,-.16),56,438)
			s+=_twin(_path("M0 359L18 384 27 439 79 462 24 458 7 441Z",STEEL,OX,1.7),328)
		1:
			s+=_path("M20 3H304L326 21V454L310 471H18L3 454V22Z",TEAK,DARK,2.8)
			s+=_at(_timber(307,39),13,427)
			s+=_path("M54 431L77 423 272 432 284 450 264 467H62L41 451Z",JADE,ALLOY,2)
			var hull=_path("M2 59H19L16 410 30 438 72 465 32 471 8 451Z",ALLOY,DARK,3.1)
			for y in [94,150,238,320,394,438]:hull+=_at(_bolt(.69),10,y)
			s+=_twin(hull,328)
		2:
			s+=_path("M13 6H310L325 24 326 446 296 471H32L2 446 3 29Z","url(#dusk)",FROST,3.1,.13)
			s+=_path("M6 417L323 418 310 459 274 472H43L18 461Z","url(#dusk)",GLASS,2.6,.91)
			var prism=_path("M0 63L12 74 15 343 8 409 69 461 25 468 4 446Z",GLASS,SPARK,1.4,.8)
			prism+=_path("M3 393L11 423 36 452 6 447ZM3 159L11 121 11 182Z",SPARK,"",1,.74)
			s+=_twin(prism,328)
		3:
			s+=_path("M4 39Q4 2 29 3H303Q324 6 324 41V443Q320 471 292 469H36Q1 473 4 436Z",WOOL,OX,3.5)
			s+=_path("M12 431Q41 411 70 422H261Q302 419 316 434L304 459 270 469H35Z","#672114")
			s+=_twin(_stitches(Vector2(8,56),Vector2(8,428),11,IVORY,2.7),328)
			s+=_stitches(Vector2(13,447),Vector2(78,465),10,IVORY,2.4)
			s+=_stitches(Vector2(253,465),Vector2(316,447),10,IVORY,2.4)
	return s

func apply(p,r:Rect2,hero:int,kind:String):
	var key=kind+str(hero)
	if not _plates.has(key):
		var body=""
		var size=Vector2i(380,160)
		match kind:
			"ribbon":
				size=Vector2i(338,78)
				body=_ribbon(hero)
			"badges":
				size=Vector2i(128,128)
				body=_dial(hero)
			"field":body=_field(hero)
			"shell":
				size=Vector2i(328,474)
				body=_shell(hero)
			_:return
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke-linecap="round" stroke-linejoin="round">'%[size.x,size.y]
		svg+=_gradients(hero)+body+'</svg>'
		var image=Image.new()
		if image.load_svg_from_string(svg,1.5)!=OK:
			push_error("Stock plate failed to print: "+key)
			return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_plates[key]=ImageTexture.create_from_image(image)
	p.draw_texture_rect(_plates[key],r,false)

func glint(p,r:Rect2,field:Rect2,hero:int,moving:bool,active:bool):
	if not moving:return
	var t=float(p.t)
	# A narrow band of reflected light stays beneath labels and rare inlay.
	if hero==2:
		var f=(sin(t*.78)*.26+.45)
		var x=field.position.x+field.size.x*f
		var y=field.position.y
		var z=field.end.y
		var w=field.size.x*.052
		for j in 2:
			p.poly(PackedVector2Array([Vector2(x+2*w,y),Vector2(x+3*w,y),Vector2(x-w,z),Vector2(x-2*w,z)]),Color(1,.96,1,.17 if j==0 else .10))
			x+=w*1.62
		return
	if not active or hero==3:return
	var tick=fposmod(t*.47,.999)
	if tick>.58:return
	var u=tick/.58
	for side in [-1,1]:
		var at=r.position+r.size*Vector2(.021 if side<0 else .979,.22+.57*(u if side<0 else 1-u))
		var d=field.size.x*.023*sin(PI*u)
		p.line(at-Vector2(0,d*4),at+Vector2(0,d*4),Color(1,.92,.64,.94),maxf(1.1,d*.45))
		p.line(at-Vector2(d,0),at+Vector2(d,0),Color(1,.99,.9,.94),maxf(1,d*.37))
