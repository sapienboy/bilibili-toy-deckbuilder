shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D mural : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crop=vec4(0.,0.,1.,1.);
uniform float clock=0.;
uniform float eclipse=0.;
uniform float release=0.;
uniform float howl=0.;
uniform vec4 seal_claw=vec4(.0);
uniform vec4 seal_reply=vec4(.0);
uniform vec3 footings=vec3(6.,1.,0.);
uniform vec3 light_color : source_color=vec3(1.,.8,.59);
uniform float power=1.;
uniform vec3 action_tint : source_color=vec3(1.,.66,.27);
uniform vec3 strike=vec3(.5,.6,0.);
uniform vec3 sweep=vec3(0.);
uniform vec3 sweep_color : source_color=vec3(1.,.68,.34);
varying vec2 board;
float grain(vec2 p){
	vec2 f=fract(p*.1017); f+=dot(f,f.yx+19.19); return fract((f.x+f.y)*f.x);
}
float curl(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),mix(grain(i+vec2(0.,1.)),grain(i+1.),f.x),f.y);
}
float cut(float x,float w,float px){
	return 1.-smoothstep(max(.0,w-px),w+px,abs(x));
}
// The chipped brass seal squeezes viscous cinnabar out onto the wood.
// Only a low ring of wet pigment catches the light; the ink stays in the grain.
vec4 impression(vec2 plank,vec4 seal,float mottling,float px) {
	vec2 at=plank-seal.xy;
	if(abs(seal.w)<.01 || max(abs(at.x),abs(at.y))>1.73) return vec4(0.);
	float age=seal.z;
	float force=abs(seal.w)*(1.-smoothstep(.065,.389,age));
	float pace=1.-exp(-54.*age);
	vec2 p=vec2(at.x*.965+at.y*.264,at.y*.965-at.x*.264);
	p/=mix(.655,.765,pace);
	float g=curl(p*vec2(6.3,7.5));
	float paper=curl(p*vec2(26.,43.)+.68*g);
	vec2 b=p+(g-.5)*.055+(paper-.5)*.044;
	float radial=length(b);
	float arris=max(abs(b.x),abs(b.y));
	float cutout=max(arris,dot(abs(b),vec2(.62)));
	float stamp=1.-smoothstep(.767,.85+px,cutout);
	float lip=cut(cutout-.77,.049,px);
	// A sun glyph and an offset glint. Broken lines expose the deep ground.
	float sun=cut(radial-.379,.054,px);
	float crossbar=cut(b.y,.058,px)*(1.-smoothstep(.30,.38,abs(b.x)));
	float glyph=max(sun,crossbar);
	float edge=clamp(1.-smoothstep(.35,.73,.67*paper+.33*mottling),.0,1.);
	float split=1.-smoothstep(.38,.87,edge);
	float dye=stamp*(.73+.27*split)*(1.-glyph*.89)+.62*lip;
	float r=mix(.38,2.02,1.-exp(-10.9*age));
	float wake=cut(radial-r,.048+age*.25,px)*smoothstep(.08,.71,paper)*exp(-10.7*age);
	float glint=(.82*lip+.59*glyph+.24*split)*exp(-12.8*age);
	vec3 wet=seal.w<.0?vec3(.045,.38,.365):vec3(.624,.047,.012);
	vec3 rim=seal.w<.0?vec3(.67,1.,.92):vec3(1.,.633,.19);
	vec3 paint=wet*dye*mix(.53,1.42,split)+rim*(wake+glint);
	return vec4(paint,clamp(dye+.78*(wake+glint),.0,1.))*force;
}
void vertex(){board=VERTEX.xz;}
void fragment(){
	vec2 a=board+vec2(0.,2.56);
	float px=clamp(fwidth(a.y)*.42,.004,.057);
	float ink=curl(a*vec2(1.57,2.91));
	float rib=curl(a*vec2(1.9,52.)+ink*2.);
	float grainy=curl(a*vec2(13.,183.)+rib*.7);
	float aged=.43*ink+.57*grainy;
	float wear=smoothstep(.18,.64,aged);
	vec3 lacquer=mix(vec3(.053,.021,.032),vec3(.25,.057,.038),.22+.34*rib+.36*ink);
	lacquer+=vec3(.05,.024,.006)*grainy;
	// A lacquer writing table with an inset black inkstone and square seal path.
	vec2 q=a-vec2(0.,1.97);
	float oct=max(max(abs(q.x),abs(q.y)),dot(abs(q),vec2(.675)));
	float border=abs(abs(q.y)-1.687);
	float trim=cut(border,.035,px)+cut(border-.105,.012,px);
	float brass=cut(oct-1.383,.037,px)+cut(oct-1.25,.016,px);
	float cheek=length(abs(q)-vec2(.901));
	brass+=cut(cheek-.164,.022,px)+cut(cheek-.25,.011,px);
	float edge=abs(max(abs(q.x),abs(q.y))-.596);
	float sigil=cut(edge,.042,px)+cut(abs(q.x)-.243,.039,px)*(1.-smoothstep(.321,.395,abs(q.y)));
	sigil+=cut(q.y,.027,px)*(1.-smoothstep(.23,.29,abs(q.x)));
	float gold=clamp(.83*trim+.89*brass+.79*sigil,0.,1.)*wear;
	vec3 body=mix(lacquer,vec3(.051,.052,.078)+.019*grainy,1.-smoothstep(1.29,1.35,oct));
	body=mix(body,vec3(.83,.435,.118)*(.49+.43*aged),gold);
	vec2 st=SCREEN_UV;
	float front=smoothstep(.05,3.8,a.y);
	vec2 ripple=vec2((ink-.5)*.017,(rib-.5)*.077+.009*sin(clock*1.27+a.y*23.+ink*3.));
	vec3 shine=textureLod(mural,vec2(crop.x+st.x*crop.z,.813-front*.601)+ripple,2.78+front).rgb;
	float gleam=exp(-146.*(st.x-.5)*(st.x-.5));
	float glint=.083+.56*smoothstep(.25,.73,aged*.71+rib*.32);
	vec3 day=mix(vec3(1.,.46,.072),vec3(.055,.50,.59),eclipse);
	day=mix(day,vec3(1.,.16,.038),release*.91);
	vec3 reflection=shine*(.23+.26*aged)*(1.-.86*eclipse);
	reflection+=day*gleam*glint*power*.72+day*glint*gold*(.14+.33*release);
	reflection*=1.-.38*howl;
	vec2 hit=(st-strike.xy)*vec2(4.6,6.8);
	vec2 trail=(st-sweep.xy)*vec2(7.9,8.2);
	vec3 bounce=action_tint*exp(-dot(hit,hit))*strike.z+sweep_color*exp(-dot(trail,trail))*sweep.z;
	float fall=1.-.40*smoothstep(.31,.57,abs(st.x-.5));
	// Tight shadows under the lamp, its saucer, the brush pot, seal paste and both stacks.
	vec2 pivot=vec2(abs(board.x)-footings.x,board.y+1.45)/footings.y;
	float overhang=board.x<0.?.303:.266;
	float pool=1.-smoothstep(.104,overhang+.1,length(pivot*vec2(.9,1.11)));
	vec2 bowl=(pivot+vec2(board.x<0.?.537:.415,board.x<0.?.128:.107));
	float dish=1.-smoothstep(.056,board.x<0.?.228:.149,length(bowl*vec2(.95,1.23)));
	vec2 folio=vec2(abs(board.x)-footings.x*.833,board.y-.51);
	float roll=1.-smoothstep(.17,.48,length(folio*vec2(.75,1.36)));
	fall*=1.-.72*max(max(pool,dish),roll);
	vec4 wet=impression(board,seal_claw,aged,px)+impression(board,seal_reply,aged,px);
	float pigment=clamp(wet.a,0.,1.);
	ALBEDO=(body*(1.-.94*pigment)+wet.rgb*.41)*fall;
	EMISSION=((body*.06+reflection+light_color*gold*.056)*(1.-pigment*.85)+bounce*(.42+.42*glint+.21*gold)+wet.rgb*.68)*fall;
	ROUGHNESS=.31+.23*aged-.17*pigment;
	METALLIC=.19+gold*.64;
}
