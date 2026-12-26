extends RefCounted
## Local backing and exposed joints in the original 300-unit plate coordinates.
## Narrow inlays take their pigment from the same costume, behind the surviving edge.
const Pen=preload("res://scripts/keeper_scars.gd")
const Whale=preload("res://scripts/broken_whale.gd")
const Masks=preload("res://scripts/broken_masks.gd")
const Sails=preload("res://scripts/broken_sails.gd")
const Clock=preload("res://scripts/broken_clocks.gd")

static func fit(plate:Dictionary,id:int,phase:int,bits:int):
	match id:
		11:_crab(plate,phase,bits)
		12:_sail(plate,phase,bits)
		13:_silk(plate,phase,bits)
		14:_clock(plate,phase,bits)
		15:_whale(plate,phase,bits)

const SEA="""
<defs>
 <radialGradient id="deep" cx=".49" cy=".45" r=".62">
  <stop stop-color="#101c2c"/><stop offset=".46" stop-color="#1b3246"/>
  <stop offset=".78" stop-color="#365362"/><stop offset="1" stop-color="#887962"/>
 </radialGradient>
 <linearGradient id="bone" x1="0" x2=".86" y2=".45">
  <stop stop-color="#7d6650"/><stop offset=".27" stop-color="#caac7e"/>
  <stop offset=".49" stop-color="#e9d7b2"/><stop offset=".72" stop-color="#bda681"/>
  <stop offset="1" stop-color="#655744"/>
 </linearGradient>
</defs>
"""

static func _whale(plate:Dictionary,phase:int,bits:int):
	# Keep the far flipper rooted below the pale throat. The second phase
	# has an open cage, so its stumps end before the hanging fin and lamp.
	plate.lining=[]
	plate.glaze=[]
	plate.front=SEA
	var base=""
	if bits&1:
		if phase==1:
			# Do not copy the closed eye into the empty mouth.
			base+=Pen.path("M9 135H83V181H9Z","url(#deep)")
			plate.front+=Whale.compose(1,1).front
			plate.glaze.append([plate.cuts[0],Vector2(94,-27),Color(.92,.92,1.,.26)])
		else:
			plate.cuts[0]=Pen.cut([134,127,141,123,148,116,149,123,156,126,164,123,162,133,165,142,163,148,158,156,148,160,146,171,140,164,136,153,131,150,134,139,129,134])
			base+=Pen.path("M124 113H170V177H124Z","url(#deep)")
			# Hollow brass cradle, with its upper and lower forks still fixed to the ribs.
			plate.front+=Pen.path("M133 150Q129 135 141 128L137 133Q131 140 134 149M145 159L151 156Q161 152 161 143L164 145Q163 155 148 160M147 116Q147 124 139 130L145 129 150 123M143 157L148 159 145 164 147 171 143 168Z","#695138")
			plate.front+=Pen.path("M132 146Q132 134 140 130M147 117L145 124 140 129M148 158Q159 155 162 146M145 161L145 167","#d9bb82",1.15)
			plate.front+=Pen.path("M133 137L136 133M154 156L158 153M145 124L143 127M144 161L145 164","#fff0c5",.62)
			plate.front+=Pen.path("M138 149Q143 138 153 136M143 151Q149 145 157 145M140 137L145 134","#789297",.45,.68)
			plate.glaze.append([plate.cuts[0],Vector2(30,1),Color(.58,.70,.83,.61)])
			plate.front+=Pen.path("M135 153L141 156 138 159 143 163 142 156 151 153 148 152M150 124L151 128 145 129 146 126 139 131M156 152L161 143 162 151","url(#bone)")
			plate.front+=Pen.fissure("M131 143L136 140 140 133M144 158L149 161 152 166M155 128L164 137 167 134","#423831","#ffe4b0",.87)
	if bits&2:
		var cut=plate.cuts.size()-1
		if phase==1:
			plate.cuts[cut]=Pen.cut([66,197,75,201,78,195,86,199,86,193,95,197,100,191,106,195,111,187,118,190,123,183,129,187,132,184,134,193,131,199,136,207,132,213,126,212,124,216,118,215,110,220,104,219,98,221,88,217,82,218,79,213,73,214,70,210])
			base+=Pen.path("M62 180H139V225H62Z","url(#deep)")
			base+=Pen.path("M73 204Q101 208 128 193M83 210Q106 215 130 203M100 217Q112 216 119 210","#76969b",.85,.53)
			plate.front+=Pen.path("M73 194Q76 202 86 209L82 203 86 205 81 198M88 191L89 199Q94 207 101 210L97 205 102 207 95 196M105 190L109 200 112 197 118 202 112 190M118 182Q119 197 128 204L126 196 130 198 126 184","url(#bone)")
			plate.front+=Pen.path("M76 196L79 201 83 205M90 193Q92 201 99 207M108 192L110 196M121 184L124 195M86 216L98 219 103 218M117 214L124 215","#f8ebc4",.64)
			plate.front+=Pen.fissure("M72 202L70 197 65 194M89 197L84 192 85 187M101 193L97 188 99 185 95 183M121 190L116 183 118 178M127 185L135 184 139 189M129 213L120 216 116 220M78 214L86 218 90 217 95 223","#69513b","#fff4d6",.87)
			plate.front+=Pen.path("M71 202L80 209 77 205 92 218 90 212 98 218 106 219 101 214 114 219 122 214 117 215Q114 218 109 217L99 221 88 217 82 218 79 213 73 214Z","url(#bone)")
			plate.glaze.append([plate.cuts[cut],Vector2(86,-15),Color(.92,.96,1.,.32)])
		else:
			plate.cuts[cut]=Pen.cut([59,165,64,164,69,169,73,166,77,160,83,164,86,158,92,157,94,152,100,155,106,152,112,155,117,161,121,165,118,174,122,183,120,189,127,201,126,205,133,215,121,212,112,204,109,201,105,203,98,196,88,194,85,191,78,193,69,187,61,182])
			base+=Pen.path("M54 148L119 142 130 189Q115 175 101 178L95 177 89 180 81 178 75 182 65 179 57 175Z","url(#deep)")
			plate.front+=Pen.path("M61 163L63 174 67 179 67 173 71 176 68 164M75 159Q73 173 83 181L81 173 86 177 82 161M91 151Q87 163 95 174L95 167 101 171 98 154M108 151Q103 163 109 169L111 166 116 170 114 156","url(#bone)")
			plate.front+=Pen.path("M63 165L66 174M77 162Q77 170 82 177M93 154L93 164 95 171M109 155L110 165","#ffedc6",.78)
			plate.front+=Pen.fissure("M62 168L60 163 64 157M80 165L79 158 83 153M93 161L98 159 97 153 100 150M111 164L113 157 121 153M120 179L126 175 123 172M87 194L79 190 73 193","#665445","#f9e0b7",.83)
			plate.glaze.append([Pen.cut([64,166,91,150,108,148,117,160,113,171,94,172,81,177,69,174]),Vector2(95,-15),Color(.98,.94,.94,.17)])
	plate.back=SEA+base

static func _silk(plate:Dictionary,phase:int,bits:int):
	plate.lining=[]
	plate.glaze=[]
	plate.front=""
	if bits&1:
		if phase==1:
			# The sleeve and the silk tassel overlap in the picture. Keep the sleeve.
			plate.cuts[0]=Pen.cut(Masks.RED_BREAK+[109,203,98,216,72,226,67,232,67,245,63,267,32,267,32,232,41,212,40,184])
			plate.glaze.append([Pen.cut([79,215,93,190,103,183,107,198,97,213,81,222]),Vector2(23,13),Color(.84,.77,.91,.52)])
		var x=0 if phase==1 else -38
		var y=0 if phase==1 else 1
		plate.front+='<g transform="translate(%d %d)">'%[x,y]+Pen.seam(Masks.RED_RIM,"#351a19","#ac703a","#f8cf8b",.94)
		plate.front+='<g opacity=".58">'+Masks.RED_TEAR+'</g></g>'
	if bits&2:
		var x=0 if phase==1 else 2
		# The robe continues diagonally under the blue jaw. Sample the adjacent
		# fold in this same costume instead of the bright trim of the next actor.
		plate.swatches[0][2]=Color(.91,.69,.96,.81)
		plate.swatches[1][2]=Color(.97,.73,.98,.65)
		plate.front+=Pen.path("M141 177Q163 219 205 230Q177 219 158 191L169 199 160 173Z","#271728",0.,.42)
		plate.front+=Pen.path("M166 206Q182 219 213 229M181 229Q195 245 220 250M153 195L158 203 165 211","#bb8a74",.51,.65)
		plate.front+='<g transform="translate(%d 0)">'%x+Pen.seam(Masks.BLUE_RIM,"#2c2221","#927149","#f4d395",.87)
		plate.front+='<g opacity=".62">'+Masks.BLUE_TEAR+'</g></g>'

static func _crab(plate:Dictionary,phase:int,bits:int):
	var shadow=""
	plate.glaze=[]
	if bits&1 and phase==1:
		# A band of shell joins the exposed walking leg to the dark carapace.
		shadow+=Pen.path("M76 216Q85 202 105 196L161 185 171 201Q143 206 127 203L114 207 108 205 104 209 99 208 87 215Z","#281c1b")
		shadow+=Pen.path("M78 215Q96 198 117 199L104 202 96 208 88 210M145 203L151 198 161 197 165 201","#503528")
		shadow+=Pen.path("M77 213L85 209 95 207 100 203M111 201L121 197 131 198","#906643",.86)
		plate.glaze.append([Pen.cut([91,205,110,199,123,193,135,195,131,201,112,206]),Vector2(-23,-27),Color(.65,.63,.60,.44)])
	if bits&2:
		# A cross-section has thickness. Leave the exposed, concave layer
		# tucked under the intact coloured shell rather than a bright sawtooth.
		if phase==1:
			shadow+=Pen.path("M154 229L164 229 163 236Q164 244 168 248L166 253 173 258 176 265 184 266 191 270 195 251 186 221Z","#653923")
			shadow+=Pen.path("M160 231L165 230 162 236M165 240L172 240 168 244M167 251L177 255 172 257M178 265L182 262 187 265","#c18e53")
			plate.glaze.append([Pen.cut([162,230,172,226,182,239,190,258,187,266,175,263,169,251]),Vector2(18,-13),Color(.93,.78,.70,.36)])
		else:
			shadow+=Pen.path("M129 201L136 205 138 211 142 212 142 222 145 225 143 235 148 241 150 248 154 249 158 257 169 262 171 232 165 201Z","#692c1e")
			shadow+=Pen.path("M138 205L141 206 144 211 139 210M144 227L147 219 151 221M145 231L151 236 149 237M157 250L156 255 165 255","#ca8244")
			plate.glaze.append([Pen.cut([137,204,148,204,166,221,171,250,161,255,151,247,145,230]),Vector2(18,-20),Color(.96,.86,.75,.36)])
	plate.back=shadow

static func _sail(plate:Dictionary,phase:int,bits:int):
	if not bits&1:return
	plate.front=Sails.compose(phase,2).front if bits&2 else ""
	var tear=plate.cuts[0]
	# The trailing edge is still anchored to the lower spar. One loose stay
	# hangs with gravity; smaller threads cling to the remaining canvas.
	if phase==1:
		plate.cuts[0]=tear.slice(0,31)+Pen.cut([177,150,181,155,186,163,179,162,190,173,194,195,245,196,302,180,304,0])
	var lacing=""
	var thread=""
	var fray=""
	if phase==1:
		lacing="M155 54L179 36 185 35 180 39M167 83L191 70 196 71 191 73M164 124L197 117 201 119"
		thread="M176 40Q181 45 184 61M188 71C201 78 194 94 202 104L206 106M201 103L202 109M196 119Q190 134 202 143L206 151M196 118Q198 135 211 137M183 92L182 97 185 99"
		fray="M168 53L179 41 176 48 183 46 176 58 178 52M180 70L195 63 185 73M162 101L182 92 172 100 192 97 181 100 176 105M170 116Q189 119 208 109L197 118 185 119M174 134L191 129 187 135 199 143 183 136"
	else:
		lacing="M179 45L199 35 202 35M182 74L195 68 201 66M188 108L205 105 212 104"
		thread="M197 36Q202 43 203 53L206 56M195 66C205 83 221 72 225 94M217 80L222 89M210 105Q205 117 223 124L224 131M211 106Q218 116 233 113"
		fray="M186 63L202 51 196 62 211 55 200 65M184 87L203 75 200 84 212 81 198 91M191 101L210 92 206 98 223 93 212 101M202 111Q209 110 221 109L214 114 224 118 210 118"
	plate.front+=Pen.path(fray,"#97331c",0.,.85)+Pen.path(fray,"#d8783b",.36,.76)
	plate.front+=Pen.path(lacing,"#431e1c",2.25)+Pen.path(lacing,"#ba7239",1.31)
	plate.front+='<g transform="translate(0 -.36)">'+Pen.path(lacing,"#f0cf82",.49)+'</g>'
	plate.front+=Pen.path(thread,"#66301c",1.19)+Pen.path(thread,"#e89d55",.56)
	plate.front+=Pen.fissure("M174 82L167 89 169 92 161 97M182 107L171 114" if phase==1 else "M192 76L184 79 180 88M204 101L188 109","#721e17","#fab777",.84)

static func _clock(plate:Dictionary,phase:int,bits:int):
	if not bits&2:return
	plate.front=Clock.compose(phase,1).front if bits&1 else ""
	var edge=plate.cuts.back()
	var brass=""
	if phase==1:
		var upper=[]
		for point in edge.slice(2,21):upper.append_array([point.x,point.y])
		brass+=Pen.seam(upper,"#592f20","#97643e","#ffd786",1.15)
		brass+=Pen.fissure("M136 29L128 32 124 40 118 41M139 43L132 49 136 51 130 59M151 74L155 82 151 90 154 97M169 72L177 78 178 83 191 87M193 59L200 69 204 68 210 73","#5c321f","#ffe89c",.84)
		brass+=Pen.path("M144 52L151 48 147 58 142 57M161 70L165 68 168 74M181 63L185 57 191 61 186 60","#8a4d24")
		brass+=Pen.path("M143 55L148 51M163 70L166 70M172 70L178 71M191 62L194 68","#fff2bc",.62)
	else:
		# The upper rings have air between them. End each metal lip at its
		# own fracture; no ink line should float across the empty sectors.
		brass+=Pen.seam([166,61,171,68,168,72],"#593a28","#ad763b","#ffdb8c",1.1)
		brass+=Pen.seam([179,95,177,101,184,100,188,105,193,100,197,104,204,96,210,98],"#593122","#a86834","#fce092",1.04)
		brass+=Pen.seam([231,73,236,76,240,70],"#442922","#a5663a","#f1c27b",1.42)
		brass+=Pen.path("M179 102L184 100 188 105 192 102 196 104 203 97 207 105 201 108 192 117 185 111","#472b20",0.,.85)
		brass+=Pen.path("M182 103L184 102 188 106 190 112M194 107L203 98 199 105M179 104L177 109 185 109M232 73L236 74 238 71","#bb8444")
		brass+=Pen.path("M185 103L188 107M195 107L201 100M179 103L173 108M194 111L192 114M235 76L237 75","#f4cf89",.69)
		brass+=Pen.fissure("M197 108L203 106 205 108 208 103M180 105L171 110 170 114M193 116L202 110 203 116","#312218","#e3ba74",.91)
		brass+=Pen.path("M172 75L176 80M216 89L218 88M205 95L211 92 211 99","#b37a3f",1.21)
	plate.front+=brass
