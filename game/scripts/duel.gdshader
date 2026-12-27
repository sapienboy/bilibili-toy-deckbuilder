shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;

uniform sampler2D turbulence : repeat_enable,filter_linear_mipmap;

float field(vec2 x) {
	return textureLod(turbulence,x,0.).r;
}
float curl(vec2 x,float t) {
	float a=field(x*.37+vec2(.08*t,.0));
	float b=field(x*.87+vec2(.19*t,.14)+a*.12);
	return (.41*a+.38*b+.21*field(x*2.8+b*.05))*2.-1.;
}

// The strips carry their own grain phase. With the table paused the entire
// image, including every speck of pigment inside a moving stroke, stands still.
float hash21(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q += dot(q, q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float grain(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
	           mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}

void fragment() {
	vec3 ink=COLOR.rgb;
	float alpha=COLOR.a;
	vec2 q=UV*2.-1.;
	float kind=UV2.x;
	if (kind<.5) {
		// Curved silk and the luminous cut in its outer selvage.
		float n=field(vec2(UV.x*.68-UV2.y*.06,UV.y*.83));
		float fibre=field(vec2(UV.x*.25-UV2.y*.015,UV.y*3.2));
		float edge=abs(q.y+.38*(n-.5));
		float rim=1.-smoothstep(.53+.36*fibre,1.,edge);
		float core=1.-smoothstep(.04,.54,edge);
		float spec=1.-smoothstep(.0,.135,abs(q.y-.20+.1*n));
		float fade=smoothstep(0.,.12,UV.x)*(1.-smoothstep(.89,1.,UV.x));
		ink=mix(ink,vec3(1.,.98,.92),.23*core+.53*spec);
		alpha*=rim*fade*(.32+.64*fibre+.20*core)*smoothstep(.12,.39,fibre+.32*core);
	} else if (kind<1.5) {
		// The low-frequency penumbra is evaluated only under its own ellipse.
		float d=dot(q,q);
		alpha*=max(0.,exp(-5.5*d)-.0041);
	} else if (kind<2.5) {
		// Tiny hot chips taper towards their tails.
		float d=abs(q.y)/(max(.001,1.-abs(q.x-.25)*(.81+.20*q.x)));
		alpha*=(1.-smoothstep(.42,1.,d))*smoothstep(-1.,-.15,q.x);
		ink=mix(ink,vec3(1.,.995,.89),smoothstep(-.5,.8,q.x)*.84);
	} else if (kind<3.5) {
		// Ink, lacquer and torn edges. The dark belly is as important on
		// a bright sunset as the narrow line of light along the cutting edge.
		float tooth=grain(vec2(UV.x*9.+UV2.y,UV.y*25.));
		float rim=abs(q.y)+.30*(tooth-.41);
		ink*=.84+.24*tooth;
		alpha*=(1.-smoothstep(.68,1.,rim))*smoothstep(0.,.09,UV.x)*(1.-smoothstep(.92,1.,UV.x));
	} else if (kind<4.5) {
		float d=length(q);
		float n=grain(q*4.+UV2.y);
		float shell=1.-smoothstep(.62,.93,d+.29*(n-.5));
		alpha*=shell;
		ink=mix(ink,vec3(1.,.965,.83),.52*smoothstep(.53,.9,d)*max(0.,-q.y));
	} else if (kind<5.5) {
		// Thin edge with a softly antialiased outline, still crisp at 2K.
		float w=clamp(fwidth(q.y)*.9,.09,.45);
		alpha*=(1.-smoothstep(.64-w,1.,abs(q.y)))*smoothstep(0.,.065,UV.x)*(1.-smoothstep(.95,1.,UV.x));
	} else if (kind>=6.5 && kind<9.5) {
		// Hot core, rolling intermediate gas and frayed outer tongues.
		// The independent noise velocities leave sparks behind the main front.
		float age=UV2.y;
		float x=UV.x;
		float y=q.y;
		vec2 flow=vec2(x*.86-age*2.21,y*.24+age*.17);
		float vortex=curl(flow*1.31,age);
		float billow=curl(flow*vec2(.76,1.7)+vortex*.36,age*3.);
		float thread=field(flow*vec2(2.21,3.02)+billow*.18);
		float edge=abs(y+.58*vortex*sqrt(x)+.15*billow);
		float taper=(1.-smoothstep(.0,.99,x));
		float end_cap=1.-smoothstep(.74+vortex*.28,1.,x);
		float envelope=(1.-smoothstep(.60,.995,abs(y)))*end_cap*smoothstep(.0,.057,x);
		float heat=(1.-edge*1.51-.23*x)+vortex*.65+billow*.53+thread*.18;
		float flame=smoothstep(.0,.43,heat)*envelope;
		vec3 cold=vec3(.04,.27,.53);
		vec3 outer=kind<7.5?vec3(.64,.098,.012):(kind<8.5?cold:vec3(.91,.31,.03));
		vec3 mid=kind<7.5?vec3(1.,.29,.022):(kind<8.5?vec3(.19,.88,1.):vec3(1.,.66,.042));
		vec3 hot=kind<7.5?vec3(1.,.84,.13):(kind<8.5?vec3(.70,.985,1.):vec3(1.,.91,.45));
		ink=mix(outer,mid,smoothstep(.12,.46,heat));
		ink=mix(ink,hot,smoothstep(.43,.93,heat+thread*.18));
		ink=mix(ink,vec3(1.,1.,.945),.98*smoothstep(.81,1.29,heat+taper*.15));
		ink+=vec3(.15,.11,.085)*smoothstep(.74,.98,thread);
		alpha*=clamp(flame*(.54+.69*heat),0.,1.);
	} else if (kind>=9.5 && kind<12.5) {
		// Suspended ink, foaming water and dry pigment use different
		// absorption and break-up across the same curved 3D strip.
		float x=UV.x;
		float y=q.y;
		float age=UV2.y;
		vec2 flow=vec2(.94*x-age*1.26,.32*y+age*.09);
		float eddy=curl(flow,age);
		float body=field(flow*vec2(1.78,2.41)+eddy*.24);
		float fibre=field(flow*vec2(.5,6.1)+vec2(.0,eddy*.33));
		float edge=abs(y+eddy*.5+(body-.5)*.20);
		float shape=(1.-smoothstep(.80,.998,abs(y)))*smoothstep(0.,.043,x)*(1.-smoothstep(.78,1.,x));
		float pigment=clamp(1.-edge*1.49+.65*eddy+.54*(body-.5)+.37*fibre,0.,1.);
		if(kind<10.5) {
			vec3 dark=vec3(.067,.025,.18);
			ink=mix(dark,vec3(.32,.11,.57),smoothstep(.25,.66,pigment));
			ink=mix(ink,vec3(.79,.65,1.),smoothstep(.53,.86,fibre+.40*eddy)*.92);
			ink=mix(ink,vec3(.6,1.,.96),.95*smoothstep(.65,.83,body+eddy*.55));
			alpha*=shape*smoothstep(.0,.41,pigment)*(.46+.48*pigment);
		} else if(kind<11.5) {
			float foam=smoothstep(.39,.80,edge+.50*eddy+.58*(fibre-.54)+.50*(body-.54));
			ink=mix(vec3(.045,.155,.24),vec3(.08,.68,.71),body);
			ink=mix(ink,vec3(.78,1.,.95),foam+.41*smoothstep(.65,.88,fibre));
			alpha*=shape*smoothstep(.05,.49,pigment)*(.52+.4*body);
		} else {
			float crack=field(vec2(x*.39-age*.03,y*3.10+eddy*.48));
			ink=mix(vec3(.26,.029,.03),vec3(.91,.158,.019),fibre);
			ink=mix(ink,vec3(1.,.76,.12),smoothstep(.44,.66,crack));
			ink=mix(ink,vec3(1.,.944,.69),smoothstep(.62,.81,fibre));
			alpha*=shape*smoothstep(.13,.33,pigment+.5*(crack-.5));
		}
	} else if (kind>12.5 && kind<13.5) {
		// An arrival sweeps a blade through its own previous hinge poses.
		// y is distance along the edge. x measures time since that pose.
		float ply=field(vec2(UV.x*.28-UV2.y*.06,UV.y*4.4));
		float sheen=smoothstep(.68,.98,UV.y+ply*.08);
		float edge=smoothstep(.948,.998,UV.y);
		ink=mix(ink,vec3(1.,.67,.145),sheen);
		ink=mix(ink,vec3(1.,.988,.86),edge*.9);
		alpha*=smoothstep(.01,.80,UV.x)*pow(UV.y,1.5)*(.20+.41*ply+.38*edge);
	} else if (kind>=13.5 && kind<14.5) {
		// A short pressure wave through suspended flecks of gold. Each call
		// advances one soft front, with detached eddies on the inside.
		float x=UV.x;
		float y=q.y;
		float age=UV2.y;
		vec2 z=vec2(1.31*x-age*1.43,y*.75+age*.17);
		float plume=curl(z,age);
		float furrow=field(z*vec2(2.1,1.07)+.32*plume);
		float drag=field(vec2(.71*x-age*.94,4.37*y+plume*.29));
		float r=abs(y+.031*plume);
		float d=1.-x-.292*r*r-.041-.034*plume-.017*(furrow-.5);
		float core=exp(-abs(d)*47.);
		float silk=smoothstep(-.072,.126,d)*(1.-smoothstep(.053,.67,d));
		float fin=clamp(.47+.57*plume+.62*(drag-.42)+.26*sin(27.*d+6.*plume),.0,1.);
		float rim=exp(-abs(d+.012)*10.4);
		float wave=rim*.73+silk*(.27+.37*fin)+core;
		float glow=clamp(core*1.18+(.73*fin+.15)*wave+.27*drag,.0,1.);
		vec3 oxidized=vec3(.164,.041,.037);
		ink=mix(oxidized,vec3(.945,.309,.034),smoothstep(.275,.812,glow));
		ink=mix(ink,vec3(1.,.83,.37),smoothstep(.66,.96,glow));
		ink+=vec3(.0,.2,.6)*smoothstep(.36,.88,core);
		float soften=(1.-smoothstep(.45,1.,r+.146*plume))*smoothstep(.0,.31,x)*(1.-smoothstep(.985,1.,x));
		alpha*=soften*min(1.,wave*1.69)*(.72+.28*furrow);
	} else if (kind>=14.5 && kind<15.5) {
		// A wet wash torn into strands by the second swipe. Cinnabar and
		// foam do not share the dry brush's lengthwise grain.
		float t=UV2.y;
		float x=UV.x;
		float y=q.y;
		vec2 vat=vec2(x*.57-t*.88,y*.36);
		float twist=curl(vat,t);
		float fibre=field(vec2(vat.x*.56,3.68*y+.21*twist));
		float wet=field(vat*vec2(2.75,5.4)+twist*.39);
		float dist=abs(y+twist*.42+(wet-.44)*.23);
		float tooth=fibre*.47+.48*wet+.16*twist;
		float edge=dist+.29*(1.-tooth);
		float cap=smoothstep(.0,.15,x)*(1.-smoothstep(.85,.999,x));
		float silver=smoothstep(.52,.83,tooth+.32*dist);
		ink=mix(vec3(.039,.061,.12),vec3(.033,.255,.298),wet*.65+fibre*.27);
		ink=mix(ink,vec3(.18,.675,.657),silver*silver);
		ink+=vec3(.36,.56,.52)*smoothstep(.62,.84,tooth)*wet;
		alpha*=cap*(1.-smoothstep(.35,1.15,edge))*smoothstep(.02,.34,tooth+.27*(1.-dist));
	} else {
		float d=abs(q.y);
		alpha*=exp(-3.7*d*d)*smoothstep(0.,.11,UV.x)*(1.-smoothstep(.89,1.,UV.x));
	}
	ALBEDO=ink;
	ALPHA=clamp(alpha,0.,1.);
}
