shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D mural : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crop = vec4(0.,0.,1.,1.);
uniform vec3 wood : source_color=vec3(.3,.2,.15);
uniform vec3 brass : source_color=vec3(.87,.58,.24);
uniform vec3 light_color : source_color=vec3(1.,.8,.59);
uniform float gleam=0.0;
uniform float clock=0.;
uniform float grain_key=0.;
uniform float is_stone=0.;
uniform float wetness=.3;
uniform float power=1.;
varying vec2 deck;

float noise2d(vec2 p){
	vec2 v=fract(p*vec2(.1031,.11369));
	v+=dot(v,v.yx+19.19);
	return fract((v.x+v.y)*v.x);
}
float noise(vec2 p) {
	vec2 v=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(noise2d(v),noise2d(v+vec2(1.,0.)),f.x),
		mix(noise2d(v+vec2(0.,1.)),noise2d(v+vec2(1.)),f.x),f.y);
}
void vertex(){deck=VERTEX.xz;}
void fragment(){
	vec2 a=deck+vec2(0.,2.56);
	float row=floor(a.y*3.1);
	float pitch=mix(3.8,2.22,is_stone);
	vec2 tile=vec2((a.x+row*1.6)/pitch, a.y*3.1);
	vec2 frac=fract(tile);
	float id=noise2d(floor(tile)+grain_key);
	float d=min(min(frac.x,1.-frac.x)*pitch,min(frac.y,1.-frac.y)/3.1);
	float crack=smoothstep(.002,.015,d);
	float ridge=(1.-smoothstep(.011,.028,d))*crack;
	float fine=noise(290.*a+vec2(5.,2.))-.5;
	float curl=noise(a*vec2(1.65,4.4)+id*42.);
	float grain=noise(a*vec2(2.5,86.)+curl*7.);
	float weather=noise(a*vec2(3.8,17.)+fine*.36);
	float marks=mix(grain,weather,is_stone);
	vec3 ground=wood*(.65+marks*.24+curl*.18+fine*.18+id*.23);
	ground=mix(ground*.37,ground,crack)+brass*.126*ridge;
	float edge=abs(a.y-.25);
	float rim=1.-smoothstep(.011,.025,abs(edge-.068));
	float rail=1.-smoothstep(.006,.015,abs(abs(a.x)-5.63));
	float copper=clamp(rim+rail,0.,1.);
	ground=mix(ground,brass,copper*(.53+.25*weather));
	vec2 pos=vec2(SCREEN_UV.x,1.26-SCREEN_UV.y*.69);
	vec2 mirror=crop.xy+pos*crop.zw;
	mirror.y+=fine*.025+marks*.03;
	vec3 behind=textureLod(mural,mirror,3.6).rgb;
	float sheen=pow(max(.001,1.-abs(SCREEN_UV.x-gleam)),6.);
	float gold=smoothstep(.27,.84,weather+fine*.26+sin(clock*.48)*.06)*sheen;
	float gloss=.13+gold*.61;
	ALBEDO=ground;
	ROUGHNESS=clamp(.68-wetness*.27+fine*.18-gloss*.14,.23,1.);
	METALLIC=.08+copper*.32;
	EMISSION=ground*.17+wetness*behind*(.11+.4*weather)*crack+light_color*(.06+copper*.38)*gold*power;
}
