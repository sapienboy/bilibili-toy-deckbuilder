extends RefCounted
## The bell still hangs on the crab. Only the two knotted ends of its
## hammer cord and the mineral layers of the great claw remain.
const Pen=preload("res://scripts/keeper_scars.gd")

static func _hemp(x:int,y:int,angle:int,scale:float)->String:
	var end='<g transform="translate(%s %s) rotate(%s) scale(%s)">'%[x,y,angle,scale]
	end+=Pen.path("M-4 -3Q2 -5 5 -2L4 1 5 4 3 6 4 10 2 8 0 15 -2 9 -5 12 -4 6 -5 2Z","#3e1b15")
	end+=Pen.path("M-4 -3L4 -2 3 2 5 4 1 4 3 6 1 9 0 6 -3 10 -4 7 -1 3 -4 4","#a52a18")
	end+=Pen.path("M-4 -2L1 -4 2 -2 -1 0M-4 5L1 1 -1 5 -4 7M1 6L3 4 3 7 1 10","#dc6035")
	end+=Pen.path("M4 3L7 9 6 15 9 18M-4 7Q-9 9 -7 19L-8 21M-1 8Q0 16 -3 17L-2 24M0 11L3 18 2 20","#5c281b",1.6)
	end+=Pen.path("M4 4L7 10 6 15 8 17M-3 7Q-8 9 -7 15M-2 21L-2 17 0 12M1 10L2 17M-6 11L-10 14M-3 -2L1 -4M-1 1L-4 5","#ce4c24",.89)
	end+=Pen.path("M-5 12L-3 9 -4 17M4 6L6 7 4 11M3 1L1 3 0 1 -2 3M-2 22L-1 23 -2 25","#edaa63")
	return end+"</g>"

static func _mallet(cuts:Array,phase:int)->String:
	if phase>1:
		cuts.append(Pen.cut([0,137, 23,136, 26,139, 32,136, 37,139, 43,141, 43,149, 54,151,
			58,155, 62,158, 53,164, 38,175, 24,189, 0,193]))
		return _hemp(34,137,17,.89)
	cuts.append(Pen.cut([76,218, 84,214, 94,211, 108,207, 112,197, 118,196, 120,199, 124,201,
		130,192, 137,196, 141,194, 144,201, 177,200, 173,210, 168,221, 156,225,
		151,231, 138,235, 126,242, 104,253, 73,254]))
	var fiber=_hemp(116,196,27,1.02)+_hemp(136,195,-14,.78)
	# The rear knee was hidden behind the hammer, just under the bell.
	fiber+=Pen.path("M66 223L77 209 83 210 91 207 97 207 91 213 82 218 75 221 70 229Z","#372b25")
	fiber+=Pen.path("M68 223L77 210 81 211 74 214 76 217 87 212 77 219 69 227","#5b4332")
	fiber+=Pen.path("M70 219L76 211 79 213 81 218M79 211L94 208","#84603f",.85)
	fiber+=Pen.path("M74 214L77 213 78 219M82 216L88 214 85 217M70 224L74 220","#251d1d",.76)
	fiber+=Pen.path("M107 205L110 210 109 216 102 222M140 199L145 204 144 208 149 215","#642314",1.3)
	fiber+=Pen.path("M107 205L109 210 108 215 102 222M141 199L145 204 144 208","#cc5a2d",.65)
	return fiber

static func _claw(cuts:Array,phase:int)->String:
	var edge=[]
	var art=""
	if phase==1:
		edge=[154,229, 161,231, 169,227, 165,235, 173,233, 175,241, 170,243, 176,249, 170,253,
			178,257, 176,263, 184,260, 186,268, 191,269]
		cuts.append(Pen.cut([86,262, 115,249, 132,241, 146,233, 153,224]+edge+[193,288, 86,292]))
		art+=Pen.fissure("M163 231L163 224 176 221 174 215 181 209M171 244L181 239 188 241 196 234 202 235 205 230M184 260L191 251 203 250M173 232L177 228 182 228 180 223")
		art+=Pen.path("M176 240L174 246 186 242 178 246 181 251 175 249 170 242M165 232L169 224 168 231 176 226 171 235M186 258L191 252 189 259","#67422c")
		art+=Pen.path("M171 235L175 230 178 232 175 236M174 245L180 242 176 247M180 256L187 250 184 257M186 257L191 251 187 260","#eab65d")
		art+=Pen.fissure("M188 241L189 236 184 235M191 251L192 246 201 243M173 216L167 216M182 229L189 225 189 220","#0c393d","#bdc5a4",.66)
	else:
		edge=[130,201, 136,204, 141,199, 143,210, 150,207, 148,219, 155,222, 148,228,
			151,231, 145,240, 154,239, 153,248, 159,247, 158,255, 168,253, 169,262]
		cuts.append(Pen.cut([29,274, 42,253, 68,233, 78,224, 94,213, 105,206, 118,197, 124,194]+edge+[171,289, 21,287]))
		# Two narrow walking legs are visible behind the extended claw.
		art+=Pen.path("M68 227L71 220 75 221Q72 233 74 243Q69 240 68 227M104 203L106 197 111 199 106 212M119 193L124 190 118 203","#362729")
		art+=Pen.path("M70 228L72 237M105 208L107 201M120 195L121 194","#533937",.85)
		art+=Pen.fissure("M137 205L142 196 138 192 150 186 150 180M150 209L161 203 158 196 163 195 169 187M149 226L158 230 173 225 177 228 183 216 192 218M158 251L171 240 178 242")
		art+=Pen.path("M146 221L155 217 153 223 161 227 156 230 151 226 148 233M149 210L152 200 153 208 158 205 155 211M158 249L165 241 165 253","#551b18")
		art+=Pen.path("M143 209L145 205 143 194 147 202M150 230L154 223 155 227 162 228 155 230M154 239L158 234 158 243M159 249L163 245 164 253","#e5a258")
		art+=Pen.fissure("M161 204L165 207 173 198M172 225L169 219 174 211M177 228L187 233 192 227M165 244L170 245 174 251","#962819","#f4cd8a",.75)
	return Pen.seam(edge,"#381719","#ba6633","#ffe6ac",1.43)+art

static func compose(phase:int,bits:int)->Dictionary:
	var cuts=[]
	var front=""
	if bits&1:front+=_mallet(cuts,phase)
	if bits&2:front+=_claw(cuts,phase)
	if bits==3 and phase==1:
		# The two objects meet along this sliver of the copper binding.
		cuts.append(Pen.cut([125,237, 151,227, 154,231, 129,246]))
	return {"cuts":cuts,"window":Rect2(8,121,206,159),"front":front}
