extends RefCounted
## The bronze fittings remain attached to the controls. The lower cheeks,
## jaw, chin chain and tassel fall away, exposing the inked inner robe.
const SILK="""
<defs>
 <linearGradient id="pleat" x1="0" y1=".45" x2=".9" y2=".1">
  <stop stop-color="#211c2d"/><stop offset=".31" stop-color="#4e364c"/>
  <stop offset=".49" stop-color="#796075"/><stop offset=".58" stop-color="#402c42"/>
  <stop offset=".75" stop-color="#281d32"/><stop offset="1" stop-color="#725168"/>
 </linearGradient>
 <linearGradient id="hem" x2=".45" y2=".88">
  <stop stop-color="#23172a"/><stop offset=".4" stop-color="#37263e"/>
  <stop offset=".64" stop-color="#624759"/><stop offset=".78" stop-color="#936e79"/>
  <stop offset="1" stop-color="#3d2a42"/>
 </linearGradient>
</defs>
"""
const RED_BREAK=[45,178, 54,181, 58,179, 60,184, 64,180, 68,186, 69,193, 75,190, 79,197, 83,195,
	82,190, 88,188, 85,183, 91,183, 92,178, 97,182, 101,180, 105,185, 109,188]
const RED_RIM=[50,180, 54,181, 58,179, 60,184, 64,180, 68,186, 69,193, 75,190, 79,197, 83,195,
	82,190, 88,188, 85,183, 91,183, 92,178, 97,182, 101,180, 105,185]
const BLUE_BREAK=[138,183, 143,177, 149,182, 152,178, 155,179, 154,174, 158,172, 160,177, 165,180,
	161,186, 165,190, 173,186, 177,194, 182,192, 185,195, 191,192, 193,198, 197,195, 201,198, 206,194, 210,195]
const BLUE_RIM=[143,177, 149,182, 152,178, 155,179, 154,174, 158,172, 160,177, 165,180,
	161,186, 165,190, 173,186, 177,194, 182,192, 185,195, 191,192, 193,198, 197,195, 201,198, 206,194]
const RED_TEAR="""
<path d="M88 160L82 166 84 170 79 175 81 178 74 182 79 189 75 192" fill="none" stroke="#e7bd78" stroke-width="2.1"/>
<path d="M88 160L82 166 84 170 79 175 81 178 74 182 79 189 75 192M79 175L73 172 69 173 65 168M77 185L71 187 66 182M86 166L95 169 98 167M59 178L61 173 59 172" fill="none" stroke="#180e1a" stroke-width="1.1"/>
<path d="M71 181L75 183 77 180 78 186 81 189 75 191 73 187Z" fill="#1c1220"/>
<path d="M76 184L78 186 76 190 75 186ZM65 180L65 175 68 181Z" fill="#d29357"/>
<path d="M93 182L95 174 92 173 94 170M75 172L71 168M61 176L66 177" fill="none" stroke="#110f18" stroke-width=".67"/>
<path d="M95 180L94 191 97 195M95 187L92 191" fill="none" stroke="#5c3424" stroke-width="1.45"/>
<path d="M94 179L94 189 96 192M94 185L91 190" fill="none" stroke="#edc37d" stroke-width=".52"/>
"""
const BLUE_TEAR="""
<path d="M172 159L171 163 175 167 171 171 177 175 174 179 179 184 175 189 179 194" stroke="#ead097" stroke-width="1.7" fill="none"/>
<path d="M172 159L171 163 175 167 171 171 177 175 174 179 179 184 175 189 179 194M174 179L163 175 159 169M175 168L184 167 189 163M177 186L185 183 188 178M202 196L199 188 203 183" stroke="#15101b" stroke-width="1.26" fill="none"/>
<path d="M171 171L177 175 173 180 164 176 172 177ZM178 181L182 183 178 190 176 187Z" fill="#1b1422"/>
<path d="M167 179L173 182 174 188 170 184ZM194 189L193 196 196 193ZM148 176L150 178 148 181Z" fill="#e8bf7a"/>
<path d="M147 182Q145 195 150 202L150 206M147 191L144 198M150 201L154 203" fill="none" stroke="#261424" stroke-width="1.65"/>
<path d="M147 183Q145 195 150 202L150 206M147 191L144 198M150 201L154 203" fill="none" stroke="#b15b37" stroke-width=".81"/>
"""
const BLUE_FOLDS="""
<path d="M130 150Q179 138 210 165Q260 213 238 270Q202 289 166 266Q121 221 130 150Z" fill="url(#pleat)"/>
<path d="M139 164Q153 219 201 265Q160 218 170 205Q176 219 221 240Q185 224 178 191Z" fill="#1d192b" opacity=".87"/>
<path d="M148 174Q157 198 172 213L158 187Q177 221 207 225Q179 216 158 171Z" fill="#826075" opacity=".5"/>
<path d="M169 158Q190 193 218 197L231 203Q219 207 205 199Q214 212 245 222Q221 222 201 211Q188 201 182 181Z" fill="url(#hem)"/>
<path d="M165 187Q181 211 195 216C204 221 224 220 233 229Q222 223 215 227Q199 223 183 213Z" fill="#ac846f" opacity=".63"/>
<path d="M173 194Q184 217 208 224M161 203Q172 224 182 230M184 226Q202 247 230 246M195 205Q210 220 225 220" stroke="#af8272" opacity=".64" stroke-width=".66" fill="none"/>
<path d="M196 216C187 213 192 203 198 207Q202 209 198 212Q194 210 197 208M194 214C183 213 184 202 182 203M199 212Q202 216 208 212M193 207Q189 211 195 215M198 218Q213 218 228 231" fill="none" stroke="#d4b17f" opacity=".78" stroke-width=".82"/>
<path d="M190 212L187 209 187 212 190 214M185 205L188 206 187 203M206 218L209 214 211 218 208 219M213 219L215 222 211 220M175 204L171 196 176 199Z" fill="#c4996a"/>
<path d="M175 221L188 231 177 226M167 205L163 191 169 199M189 241L193 246 183 239ZM199 231Q208 238 222 240L204 234" fill="#9b7880" opacity=".45"/>
<path d="M139 175Q155 175 157 168L174 177 193 180 217 191Q195 212 177 196Q143 187 139 175Z" fill="#140e1d" opacity=".61"/>
"""

static func _contour(values:Array,shift:Vector2)->PackedVector2Array:
	var points=PackedVector2Array()
	for i in range(0,values.size(),2):points.append(Vector2(values[i],values[i+1])+shift)
	return points

static func _rim(coords:Array,shift:Vector2,cracks:String)->String:
	var text=""
	for i in range(0,coords.size(),2):text+="%s,%s "%[coords[i],coords[i+1]]
	var art='<g transform="translate(%s %s)">'%[shift.x,shift.y]
	art+='<polyline points="'+text+'" fill="none" stroke="#24151c" stroke-width="2.32"/>'
	art+='<polyline points="'+text+'" fill="none" stroke="#925532" stroke-width="1.38"/>'
	art+='<polyline points="'+text+'" fill="none" stroke="#efc485" stroke-width=".55" transform="translate(0 -.45)"/>'
	for i in range(2,coords.size()-2,4):
		var a=Vector2(coords[i],coords[i+1])
		var b=Vector2(coords[i+2],coords[i+3])
		var tip=a.lerp(b,.41)+Vector2(-.53,1.3+i%3*.32)
		art+='<path d="M%s %sL%s %s %s %sZ" fill="#c08148"/>'%[a.x,a.y,tip.x,tip.y,b.x,b.y]
	return art+cracks+'</g>'

static func compose(phase:int,bits:int)->Dictionary:
	var cuts=[]
	var swatches=[]
	var back=""
	var front=""
	if bits&1:
		var red=Vector2.ZERO if phase==1 else Vector2(-38,1)
		if phase==1:
			cuts.append(_contour(RED_BREAK+[108,199, 98,214, 71,225, 67,232, 68,242, 65,248, 65,271, 28,272, 29,186],red))
			back+="""<path d="M111 147Q100 165 90 187Q91 202 75 220Q84 219 86 212Q74 231 70 232Q91 227 103 207L92 226 113 227Z" fill="url(#hem)"/>
			<path d="M105 187Q106 207 86 218L104 195M102 179Q99 206 82 212L103 197M89 218Q94 212 98 212" stroke="#956875" fill="none" stroke-width=".84"/>
			<path d="M100 181L89 195 84 213 95 202Z" fill="#26192e"/>"""
		else:
			cuts.append(_contour(RED_BREAK+[110,203, 106,214, 93,221, 69,227, 68,234, 68,242, 66,245, 66,271, 28,272, 29,186],red))
			# The second mask hangs further forward, clear of the silk.
		front+=_rim(RED_RIM,red,RED_TEAR)
	if bits&2:
		var blue=Vector2.ZERO if phase==1 else Vector2(2,0)
		var edge=[208,205, 203,215, 194,221, 201,230, 210,236, 227,240, 222,245, 222,253, 218,257,
			206,262, 198,257, 193,250, 191,243, 181,239, 177,230, 176,223, 158,219, 148,214, 140,203]
		if phase>1:
			edge=[208,205, 203,215, 191,221, 196,228, 212,230, 220,233, 226,239, 218,244, 216,254, 199,261, 189,255,
				183,244, 175,234, 172,223, 158,219, 148,214, 140,203]
		var loss=_contour(BLUE_BREAK+edge,blue)
		cuts.append(loss)
		back+=BLUE_FOLDS
		# Restore the silk under the plaque from the moon moth's inner
		# mantle on the same sheet. This is a rigid swatch, with no resampling
		# or animated distortion of the original drawing.
		var lining=PackedVector2Array()
		for pt in loss:lining.append((pt-blue+Vector2(-8,151))/600.)
		swatches.append([loss,lining,Color(1.02,.62,.91,.73)])
		var silk=PackedVector2Array()
		for pt in loss:silk.append((pt-blue+Vector2(38,264))/600.)
		swatches.append([loss,silk,Color(1.03,.68,.93,.72)])
		front+=_rim(BLUE_RIM,blue,BLUE_TEAR)
	return {"cuts":cuts,"swatches":swatches,"window":Rect2(0,145,232,134),"back":SILK+back,"front":front}
