shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// The eye is registered in the original 2066 × 761 painting. Only solar
// plasma, submerged light and suspended ink move. Cabinet joinery stays still.
uniform sampler2D mural : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crop=vec4(0.,0.,1.,1.);
uniform float clock=0.;
uniform float eclipse=0.;
uniform float release=0.;
uniform float press=0.;
uniform float howl=0.;
uniform float exposure=1.;
uniform float focus=.58;

float ash(vec2 x){
	vec3 p=fract(vec3(x.xyx)*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float fibre(vec2 p){
	vec2 v=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(ash(v),ash(v+vec2(1.,0.)),f.x),mix(ash(v+vec2(0.,1.)),ash(v+1.),f.x),f.y);
}
void fragment(){
	vec2 q=crop.xy+UV*crop.zw;
	vec2 pt=(q-vec2(.5,.403))*vec2(2.715,1.);
	float r=length(pt);
	float lens=focus+smoothstep(.69,1.44,abs(pt.x))*.77+smoothstep(.23,.56,-pt.y)*.44;
	vec3 body=textureLod(mural,q,lens).rgb;
	vec3 fog=textureLod(mural,q,lens+2.4).rgb;
	float gold=smoothstep(.10,.39,body.r-body.b);
	float glint=smoothstep(.52,.94,dot(fog,vec3(.3,.6,.1)));
	float t=clock;
	// Rays that separate around the disk and graze the pigeonholes.
	float beam=pt.x/(1.+q.y*.39)+.173*q.y;
	float caustic=sin(46.*beam+.66*cos(23.*beam-t*.54)+t*.39);
	caustic+=.32*sin(99.*beam-t*.71)+.13*cos(211.*beam+.86*t);
	float curtain=(.16+.70*smoothstep(.19,1.38,caustic))*(1.-smoothstep(-.03,.78,q.y));
	float floor_fog=smoothstep(.38,.84,q.y)*(1.-smoothstep(.32,1.25,abs(pt.x)));
	vec3 cold=vec3(.13,.78,.86);
	vec3 hot=vec3(1.,.51,.19);
	vec3 body_tone=mix(vec3(.86,.96,1.04),vec3(1.,.82,.90),release*.69);
	vec3 ink=mix(body,fog,.078)*body_tone;
	ink*=1.-.19*eclipse-.21*smoothstep(.47,1.36,abs(pt.x));
	ink+=cold*(curtain*.25*(1.-.77*gold)+.126*floor_fog)*(1.-.61*release);
	ink+=fog*(.18+press*.11)*glint;
	// The claw inks out a date. Fibrous washes coalesce inside the old
	// brass rim. In the last act the red underprint shines back through it.
	float disk=1.-smoothstep(.182,.195,r);
	float frame=1.-smoothstep(.30,.34,r);
	if(r<.40){
		float whirl=sin(33.*r-.84*t)*.72;
		vec2 bend=vec2(pt.y,-pt.x)*(.23+.38*whirl);
		float l=fibre((pt+bend)*22.+vec2(t*.19,-t*.26));
		float cloud=fibre(pt*12.+l*.66-vec2(t*.11,t*.36));
		float scroll=fibre((pt+bend)*48.+cloud*1.8+vec2(.27*t,-.62*t));
		float deform=cloud*.46+scroll*.22+l*.32;
		float front=pt.y+.19-.53*eclipse+.145*(deform-.5)+.021*sin(pt.x*27.+.76*t);
		float wash=(1.-smoothstep(-.033,.012,front))*smoothstep(.12,.81,eclipse);
		// The day is rubbed out with blue ink. Veins follow the painted
		// clouds and leave a few thin streaks of the gold underneath.
		vec2 swirl=pt+vec2(-pt.y,pt.x)*(.74+.57*sin(27.*r-t*.59)+.089*scroll);
		float tide=fibre(52.*swirl+2.73*cloud+1.41*scroll+vec2(.19*t,-.08*t));
		float vein=smoothstep(.40,.77,deform*.66+tide*.34);
		float drag=.5+.5*sin(110.*r-5.2*cloud+2.8*tide+2.4*l-.8*t);
		float etch=smoothstep(.48,.91,vein*.61+tide*.18+drag*.27);
		float fleck=fibre(168.*swirl+2.36*tide);
		float line=etch*(.64+.36*fleck)+.12*vein;
		vec3 blue=mix(vec3(.027,.088,.137),vec3(.048,.392,.46),vein*.78+line*.22);
		float amber=smoothstep(.42,.87,etch)*(.15+.85*drag);
		blue+=gold*body*vec3(.16,.145,.153);
		blue+=cold*(line*.26+smoothstep(.865,.941,fleck)*.31);
		float halo=exp(-abs(r-.178+.007*(cloud-.5))*130.);
		blue+=hot*(.48*amber+halo*(.16+.47*vein));
		ink=mix(ink,blue,wash*disk);
		vec3 ruby=mix(vec3(.63,.075,.025),vec3(.99,.475,.096),.55*vein+.33*line);
		ink=mix(ink,ink*.39+ruby*.79+hot*halo*.42,release*disk);
		ink+=vec3(1.,.87,.52)*(.27*vein+.069)*disk*(1.-.88*wash)*(1.-.51*release);
		ink+=hot*gold*frame*(.045+.063*whirl+.20*release+.10*press);
	}
	float rim=exp(-abs(r-.302)*59.);
	float leak=exp(-r*r*6.6)*(.10+.053*sin(t*1.3)+press*.065+.12*release);
	float spill=exp(-43.*pt.x*pt.x)*smoothstep(.235,.47,pt.y);
	ink+=hot*((leak+.067*rim)*(1.-eclipse*.86)+spill*(.14+.32*release));
	ink+=cold*eclipse*(.34*rim+.053*frame);
	// For a fraction of a beat the brass disk gives up its light to the
	// crest. Let the sun cool before the bright wave crosses it.
	ink=mix(ink,ink*vec3(.62,.54,.69)+vec3(.0,.007,.038),howl*release*(.23+.77*frame));
	ink+=hot*(curtain*release*.18+.07*floor_fog*release);
	ink*=1.-.74*smoothstep(.45,.54,abs(UV.x-.5))+.14*(exposure-1.);
	ALBEDO=clamp(ink,vec3(0.),vec3(1.));
}
