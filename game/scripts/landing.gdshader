shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D mural : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crop = vec4(0.,0.,1.,1.);
uniform vec3 wood : source_color=vec3(.3,.2,.15);
uniform vec3 brass : source_color=vec3(.87,.58,.24);
uniform vec3 light_color : source_color=vec3(1.,.8,.59);
uniform vec3 night : source_color=vec3(.1,.15,.24);
uniform float gleam=.5;
uniform float clock=0.;
uniform float grain_key=0.;
uniform float is_stone=0.;
uniform float wetness=.3;
uniform float power=1.;
uniform float sea=0.;
uniform float shelf=.91;
uniform float reach=6.;
uniform vec3 footings=vec3(6.,1.,0.);
uniform vec3 action_tint : source_color=vec3(1.,.66,.27);
uniform vec3 strike=vec3(.5,.6,0.);
uniform vec3 sweep=vec3(0.);
uniform vec3 sweep_color : source_color=vec3(1.,.68,.34);
varying vec2 deck;

float hash(vec2 p){
	vec2 v=fract(p*vec2(.1031,.11369));
	v+=dot(v,v.yx+19.19);
	return fract((v.x+v.y)*v.x);
}
float noise(vec2 p){
	vec2 v=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(v),hash(v+vec2(1.,0.)),f.x),
		mix(hash(v+vec2(0.,1.)),hash(v+vec2(1.)),f.x),f.y);
}
float line(float d,float w,float px){
	return 1.-smoothstep(max(0.,w-px),w+px,abs(d));
}
void vertex(){deck=VERTEX.xz;}
void fragment(){
	vec2 a=deck+vec2(.0,2.56);
	float px=clamp(fwidth(a.y)*.46,.005,.06);
	float seed=grain_key+19.;
	float wash=noise(a*vec2(2.,3.)+seed);
	float grain=noise(a*vec2(22.,35.)+seed+2.*wash);
	float splits=noise(a*vec2(3.,84.)+wash*6.+grain*.2);
	float worn=mix(.25*wash+.75*splits,.47*wash+.53*grain,is_stone);
	// Physical joints: wider flagstones than planks, staggered ends,
	// a broken bevel and small warm glints on the upper lip of each slab.
	float pitch=mix(.277,.543,is_stone);
	float width=mix(3.55,1.48,is_stone);
	vec2 tile=vec2((a.x+width*.5)/width,(a.y-.25)/pitch);
	tile.x+=floor(tile.y)*.5;
	float variant=hash(floor(tile)+seed);
	vec2 f=fract(tile);
	vec2 border=min(f,1.-f)*vec2(width,pitch);
	float d=min(border.x,border.y)+.022*(worn-.5);
	float seam=smoothstep(.001,.011+px*.7,d);
	float lip=line(f.y*pitch-.019,.009,px)*(.17+.71*worn);
	float glaze=noise(a*vec2(.67,1.93)+vec2(2.,seed)+grain*.16);
	float puddle=smoothstep(.24,.67,glaze+grain*.24)*wetness;
	vec3 body=wood*(.50+.33*variant+.32*worn+.19*wash);
	body*=.32+.68*seam;
	body+=brass*lip*.20;
	// Reflect actual roofs, hanging lamps and windows from this sea, with
	// shallow ripples. The strip behind the rail matches the painted plinth.
	float front=smoothstep(.05,3.9,a.y);
	float rip=(grain-.5)*.030+(splits-.5)*.074;
	vec2 mirror=vec2(crop.x+SCREEN_UV.x*crop.z+(.5-wash)*.023,
		shelf-.028-front*.546+rip+.005*sin(clock*1.37+22.*a.y+4.*wash));
	vec3 reflected=textureLod(mural,mirror,2.15+1.3*front).rgb;
	float brightness=dot(reflected,vec3(.26,.63,.11));
	float beam=pow(clamp(1.-abs(SCREEN_UV.x-gleam),0.,1.),9.);
	float glints=smoothstep(.36,.86,.38*wash+.42*splits+.28*grain+.08*sin(clock*.92+23.*a.y));
	float glitter=beam*(.13+.87*glints);
	// Salt-worn maker's mark. A gear, a compass or a tide seal is struck
	// into the stone, with the same perspective as every joint.
	vec2 q=a-vec2(0.,1.87);
	float radius=length(q);
	float phi=atan(q.y,q.x+.00001);
	float rim=line(radius-1.37,.029,px)+line(radius-1.26,.011,px);
	float spokes=smoothstep(.90,.985,cos(32.*phi));
	float mark=rim+line(radius-1.16,.063,px)*spokes;
	if(sea==0.) {
		// A broad old arch with a pair of narrow bronze seams.
		mark=.37*mark+.6*line(abs(a.y-1.85)-1.24,.026,px);
	} else if(sea==1.) {
		mark*=.24;
	} else if(sea==2.) {
		float hem=max(0.,1.-smoothstep(.87,.94,abs(a.y-1.9)));
		body=mix(body,vec3(.39,.077,.091)*(.49+.37*worn+.15*grain),hem*.62);
		mark+=line(abs(a.y-1.9)-.85,.018,px);
	} else if(sea==4.) {
		mark*=.27;
		mark+=.68*line(radius-.83-.032*cos(6.*phi),.021,px);
	} else if(sea==5.) {
		body+=brass*.13*line(abs(a.x)-2.68,.034,px);
	}
	if(sea==3.){
		mark+=line(radius-1.52,.092,px)*smoothstep(-.22,-.10,cos(36.*phi));
		mark+=line(radius-.86,.045,px)+line(radius-.68,.012,px);
		mark+=line(radius-.56,.44,px)*smoothstep(.86,.99,cos(8.*phi));
	}else if(sea==2. || sea==5.){
		mark+=line(radius-.77-.28*cos(8.*phi),.016,px)+line(radius-.62+.18*cos(8.*phi),.018,px);
	}else{
		mark+=line(radius-.71-.39*cos(4.*phi),.022,px);
		mark+=line(radius-.39-.18*cos(4.*phi+3.14159),.024,px);
	}
	float rail=line(a.y-.255,.024,px)+line(a.y-.345,.014,px);
	rail+=line(abs(a.x)-reach*.84,.023,px)+line(abs(a.x)-reach*.86,.012,px);
	float metal=clamp(rail+.83*mark,0.,1.)*seam*smoothstep(.025,.53,worn);
	body=mix(body,brass*(.53+.53*grain),metal*.74);
	float contact=smoothstep(.24,.33,a.y);
	vec3 edge=textureLod(mural,vec2(SCREEN_UV.x,shelf+.019+(.24-a.y)*.187),1.30).rgb;
	body=mix(edge*.82,body,contact);
	float flash=exp(-dot((SCREEN_UV-strike.xy)*vec2(4.8,6.8),(SCREEN_UV-strike.xy)*vec2(4.8,6.8)))*strike.z;
	float v=1.-smoothstep(.31,.58,abs(SCREEN_UV.x-.5))*.27;
	// The poles stand on the same plane as the cast. Red opera lanterns
	// are suspended and therefore have no pedestal contact shadow.
	vec2 post=vec2(abs(a.x)-footings.x,a.y-1.11)/footings.y;
	float lamp_shadow=(1.-smoothstep(.094,.31,length(post*vec2(1.,1.12))))*footings.z;
	float reflection=exp(-46.*post.x*post.x)*smoothstep(.03,.34,post.y)*max(0.,1.-post.y*.54);
	v*=1.-.69*lamp_shadow;
	vec3 mist=night*(.08+.1*worn);
	vec3 gloss=reflected*(.09+(.19+.47*brightness)*puddle)*(.24+.76*seam);
	vec3 sun=light_color*(glitter*(.28+.84*puddle)*power*seam+reflection*(.19+.48*glints)*wetness*.92);
	vec3 wet=action_tint*flash*(.21+.5*puddle+.28*metal);
	if(sweep.z>.001){
		vec2 fall=(SCREEN_UV-sweep.xy)*vec2(8.9,8.2);
		float caustic=exp(-dot(fall,fall))*(.23+.34*glints+.58*puddle+.27*metal);
		wet+=sweep_color*sweep.z*caustic*seam;
	}
	ROUGHNESS=clamp(.78-.4*puddle+.20*(grain-.5)-.12*metal,.27,.99);
	METALLIC=.09+metal*.53;
	ALBEDO=body*v;
	EMISSION=(body*.10+mist+gloss+sun+wet+brass*metal*(.075+.13*glints))*v;
}
