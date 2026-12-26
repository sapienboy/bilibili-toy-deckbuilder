extends RefCounted
## Let the spar shear along its grain. The lee wing carries the body;
## strips of sailcloth and two loose stays follow the broken windward sail.
const Pen=preload("res://scripts/keeper_scars.gd")

static func _stay(x:int,y:int,roll:int,span:float)->String:
	var cord='<g transform="translate(%s %s) rotate(%s) scale(%s)">'%[x,y,roll,span]
	var d="M-8 3L1 0 6 -3 4 -1Q12 1 10 9C8 18 16 23 15 28L18 33M14 25L10 31"
	cord+=Pen.path(d,"#59251a",2.3)
	cord+=Pen.path(d,"#cc8444",1.18)
	cord+=Pen.path("M-6 2L3 -2M7 1Q11 4 10 8M9 12L12 19M16 29L17 30M11 28L13 27","#f3ce87",.62)
	cord+=Pen.path("M4 1L7 7 14 10 24 8 22 10Q28 11 40 4Q30 13 20 13L24 15Q12 15 7 10L9 16 3 9Z","#7a2119")
	cord+=Pen.path("M5 4Q12 13 20 9L29 10Q16 16 8 9L18 17Q5 13 5 4","#cf4021")
	cord+=Pen.path("M7 9Q13 12 21 11M3 -4L1 3M-1 -2L-3 4M33 9L38 6","#eba760",.73)
	cord+=Pen.path("M2 -1L4 2 5 -1 9 -4","#f0c372")
	return cord+"</g>"

static func _cloth(cuts:Array,phase:int)->String:
	var rig=""
	if phase==1:
		var tear=[180,40, 175,47, 184,45, 175,55, 182,56, 176,64, 186,64, 183,72, 198,67, 192,75,
			181,81, 188,81, 176,94, 182,94, 167,106, 181,101, 177,106, 187,101, 185,112, 199,110, 194,117,
			201,118, 199,126, 191,124, 190,137, 185,135, 185,146, 181,146, 182,151]
		cuts.append(Pen.cut([157,0, 181,29]+tear+[196,166, 197,184, 246,192, 290,184, 300,165, 304,0]))
		rig+=Pen.seam(tear.slice(0,48),"#5d1e1d","#c24528","#edaa65",.75)
		rig+=_stay(179,36,14,.76)+_stay(188,70,-7,.98)+_stay(197,118,-18,.92)
		rig+=Pen.path("M163 109L173 96 171 101 184 90Q178 101 163 109M162 124L179 113 182 116 197 110 183 120 168 118M171 66L182 61 179 68","#8c2419")
		rig+=Pen.fissure("M185 73L177 77 173 83 165 86M169 108L162 108 156 116M187 127L182 120 172 115M173 59L168 62 164 61","#7b2118","#ffb561",.84)
		rig+=Pen.path("M195 121Q194 137 204 139L208 144M190 136L194 147 201 147M192 140L191 150","#71261b",1.25)
		rig+=Pen.path("M194 123L200 136 209 139M190 136L194 147M183 126L184 124 188 123","#da9150",.72)
	else:
		var tear=[196,33, 201,38, 194,47, 196,47, 188,59, 204,49, 196,64, 193,66,
			200,67, 186,75, 190,80, 203,75, 196,89, 204,86, 200,97, 214,96, 204,106, 219,106, 207,116,
			225,120, 209,123, 222,132, 213,134, 221,140, 208,136, 216,152, 207,148, 214,158, 199,152, 210,167]
		cuts.append(Pen.cut([216,0, 208,18, 199,22, 202,25]+tear+[195,159, 205,173, 230,176, 245,172, 272,174, 285,177, 302,171, 305,0]))
		rig+=Pen.seam(tear.slice(2,36),"#671e15","#bc3921","#f7ad5f",.69)
		rig+=_stay(197,36,-2,.94)+_stay(196,65,-8,.76)+_stay(204,107,-22,.93)
		rig+=Pen.path("M181 98L199 91 196 95 211 86 207 93 223 86 213 95 192 99M190 124L211 116 205 120 219 126 197 124M187 67L198 56 197 62","#8b2919")
		rig+=Pen.path("M191 125L212 121 205 124 229 119Q220 127 207 126L210 130M198 92L210 91 220 86 212 93 202 92M198 134L214 136 224 143 207 137","#d85127")
		rig+=Pen.fissure("M191 84L189 89 177 96M192 109L187 111 181 115M186 73L182 75 180 80 169 85M194 50L185 55 184 61","#742016","#ffc472",.95)
	return rig

static func _crown(cuts:Array,phase:int)->String:
	var edge=[]
	if phase==1:
		edge=[34,143, 36,139, 40,141, 44,136, 48,137, 48,132, 51,136, 58,130, 61,131, 64,126]
		cuts.append(Pen.cut([17,79, 21,145]+edge+[74,121, 77,111, 73,88]))
	else:
		edge=[53,131, 57,125, 59,127, 65,120, 64,124, 71,119, 74,120, 82,111, 82,115, 91,108]
		cuts.append(Pen.cut([49,116]+edge+[99,96, 97,85, 91,89, 92,77, 82,81, 79,90, 68,95, 65,103, 59,101]))
	var chip=Pen.seam(edge,"#572416","#c38133","#ffe5a6",1.08)
	var x=edge[0]
	var y=edge[1]
	chip+='<g transform="translate(%s %s)">'%[x,y]
	chip+=Pen.path("M0 1L3 -8 1 -11 4 -10 5 -4 6 -8 7 -2M6 0L10 -10 13 -9 10 -2M14 -4L20 -17 19 -10 27 -18 26 -15 19 -6M28 -12L35 -22 36 -20 33 -13","#67351d")
	chip+=Pen.path("M1 -1L3 -9 4 -5 6 -4M7 -2L11 -9 10 -4M14 -5L18 -11 17 -6 25 -15 23 -10M28 -11L34 -19 31 -11","#e7ad48")
	chip+=Pen.path("M8 0L12 -4 14 -2M1 -1L3 -6M15 -7L18 -10M18 -6L24 -12M29 -14L34 -19","#ffe6a6",.89)
	chip+=Pen.fissure("M13 -5L16 -3 22 -8 28 -9M6 -1L9 -6M26 -11L30 -10","#602218","#faad57",.64)
	return chip+"</g>"

static func compose(phase:int,bits:int)->Dictionary:
	var cuts=[]
	var front=""
	if bits&1:front+=_cloth(cuts,phase)
	if bits&2:front+=_crown(cuts,phase)
	var lining=[]
	if bits&2 and phase>1:
		lining.append([cuts.back(),Vector2(-28,-10),Color(.88,.68,.61,.95)])
		front+=Pen.path("M55 125Q65 102 87 95M60 120L75 107 85 96M62 111L68 101 84 95","#7f2319",.65,.68)
	return {"cuts":cuts,"window":Rect2(24,16,236,149),"front":front,"lining":lining}
