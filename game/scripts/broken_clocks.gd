extends RefCounted
## Broken movement. In the first act two brass balance rods hang from a
## shoulder arm. In the second act they become a single heavy chain.
const Pen=preload("res://scripts/keeper_scars.gd")

static func _hook(x:int,y:int,angle:int,span:float)->String:
	var joint='<g transform="translate(%s %s) rotate(%s) scale(%s)">'%[x,y,angle,span]
	var link="M-1 -3Q-6 -1 -5 6C-4 13 4 13 5 6Q6 -1 2 -3M1 -5L0 3 1 7"
	joint+=Pen.path(link,"#382121",3.97)
	joint+=Pen.path(link,"#936039",3.17)
	joint+=Pen.path("M-1 -3Q-6 0 -5 6M-4 8Q0 13 4 8M1 -4L0 1M4 -1L5 4","#e9c37d",.97)
	joint+=Pen.path("M-4 4L-5 8M0 2L2 6M4 5L2 10","#573022",1.)
	var end="M0 8L-1 18M1 11L1 17M-1 15C-9 19 -6 27 -4 28L-3 26 M0 15Q6 16 6 21L5 23"
	joint+=Pen.path(end,"#392122",3.76)
	joint+=Pen.path(end,"#845632",2.95)
	joint+=Pen.path("M-1 9L-1 14M-1 15Q-6 17 -5 23M-5 25L-3 27M2 15L5 19M5 22L4 21","#e4ba7a",.93)
	joint+=Pen.path("M-5 29L-4 26 -2 25 -2 28M4 24L4 22 7 21 6 24","#f8de9b")
	joint+=Pen.path("M-6 21L-3 22 -3 18M0 6L-1 10 2 8M5 3L4 7 6 6M0 18L3 18 5 20","#547369",0.,.83)
	joint+=Pen.path("M-6 19L-4 21M-5 3L-6 2M3 10L5 7M-3 15L2 16M-1 21L-5 23M6 20L4 22","#c79556",.56)
	return joint+"</g>"

static func _weights(cuts:Array,phase:int)->String:
	if phase>1:
		# Retain the ring between the fist and the first open link.
		cuts.append(Pen.cut([0,162, 38,162, 44,164, 48,162, 54,163, 62,165, 65,191,
			77,208, 71,219, 74,238, 69,270, 0,277]))
		return _hook(47,161,7,1.14)
	cuts.append(Pen.cut([4,112, 46,112, 52,115, 60,113, 66,112, 71,114, 78,111, 79,149, 77,181,
		53,184, 53,199, 42,209, 16,215, 4,201]))
	var fitting=_hook(51,112,8,.72)+_hook(67,111,-4,.58)
	fitting+=Pen.path("M48 112L52 111 55 114 53 116 49 115M65 112L67 110 69 111 70 114 65 114","#84613f")
	fitting+=Pen.path("M48 112L52 111 53 113M65 112L67 110 69 111","#ffe1a1",.87)
	return fitting

static func _face(cuts:Array,phase:int)->String:
	var metal=""
	if phase==1:
		var edge=[131,19, 136,26, 132,31, 143,35, 139,42, 144,48, 141,57, 148,60, 145,67, 151,75,
			158,76, 160,70, 168,74, 173,65, 176,67, 184,59, 190,61, 197,56, 201,60, 208,53, 216,53]
		cuts.append(Pen.cut([97,0]+edge+[221,49, 257,27, 258,0]))
		metal+=Pen.seam(edge)
		metal+=Pen.fissure("M133 32L124 31 122 39 115 42M140 43L135 47 138 52 131 61M151 73L154 82 152 89 158 95 155 101M169 74L174 79 173 83 183 88 187 86M180 66L189 73 199 72 201 80 212 83 216 91M203 57L208 64 218 62")
		metal+=Pen.path("M154 74L153 80 150 84 148 79M173 65L174 77 169 73M135 30L136 34 132 37M200 57L206 56 208 62 210 67","#3c2016")
		metal+=Pen.path("M127 28L131 27 132 29M157 79L158 88 157 86M185 59L191 56 194 60M208 70L211 67 213 72","#ebba66")
		metal+=Pen.fissure("M143 68L139 76 131 79M129 31L131 36 124 42M154 82L165 88 167 92M189 73L192 81", "#63301f","#fdd890",.53)
	else:
		# The second hand projects through the broken outer armillary.
		# Take its point, the mounting pin and part of the top ring.
		var edge=[166,61, 171,68, 168,73, 172,75, 171,82, 178,85, 174,91, 181,94, 177,101, 184,100,
			188,105, 193,100, 197,104, 204,96, 210,98, 210,90, 215,86, 212,83, 218,76, 225,78, 230,72, 236,76, 240,70]
		cuts.append(Pen.cut([146,32]+edge+[248,64, 260,44, 255,14, 147,15]))
		metal+=Pen.seam(edge.slice(8,36))
		metal+=Pen.seam([166,61, 171,68, 169,72],"#341a19","#835031","#f5ca7a",.85)
		metal+=Pen.seam([230,72, 236,76, 240,70],"#331920","#8f5f35","#edc381",1.34)
		metal+=Pen.fissure("M177 99L172 105 168 105 161 109M184 103L187 110 183 116 187 121M201 100L210 104 213 110 223 107 225 112M213 87L219 90 225 87M235 76L237 87 245 87 244 94M166 68L163 69 160 75")
		metal+=Pen.path("M178 100L184 100 190 104 187 115 184 112 179 114 180 108 174 107M204 97L211 97 209 105 206 104M235 79L235 84 231 81","#321c1a")
		metal+=Pen.path("M183 104L186 105 186 112 182 111 180 113M177 102L181 104 178 106M204 97L208 97 206 101","#c37c37")
		metal+=Pen.path("M181 110L184 108 184 103M205 101L206 99 208 98M218 106L221 107 225 104","#ffdb8b",.84)
		metal+=Pen.path("M187 114L188 105 198 106 203 102 205 111 198 111 198 118 191 125 187 116M170 109L179 104 184 114 174 114","#4b3022",0.,.91)
		metal+=Pen.path("M191 116L191 109 194 106 197 110 201 108M193 115L198 112 196 117 192 119M175 110L177 106 180 110","#ab8452")
		metal+=Pen.fissure("M191 110L194 108 191 113 195 116 192 122M199 107L196 111 200 115M190 113L182 113 180 119","#351c18","#d1a461",.75)
	return metal

static func compose(phase:int,bits:int)->Dictionary:
	var cuts=[]
	var front=""
	if bits&1:front+=_weights(cuts,phase)
	if bits&2:front+=_face(cuts,phase)
	return {"cuts":cuts,"window":Rect2(24,10,226,201),"front":front}
