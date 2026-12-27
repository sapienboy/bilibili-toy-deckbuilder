shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never, blend_mix;
// Dimensions are in logical table pixels at the sail's own depth. The moving
// camera, the solid piers and the occluding boat remain in ordinary 3D space.
uniform float pixel;
uniform vec2 table;
uniform int sea;
uniform bool hall;
uniform float clock;
uniform vec3 rim : source_color;
uniform vec3 branch;
uniform vec3 bob;
varying float opacity;
varying float light;
varying float dye;

vec2 turn(vec2 p,float a){
	float c=cos(a),s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c))*p;
}
float windowed(float u){
	return smoothstep(.01,.115,u)*(1.-smoothstep(.82,1.,u));
}

void vertex(){
	vec4 lane=INSTANCE_CUSTOM;
	float n=round(lane.x*10.);
	float phase=6.2831853*lane.y;
	float s=lane.z;
	dye=lane.w;
	float d=12.3+6.9*s;
	float t=clock;
	float u=fract(lane.y+t*(.085+.044*dye));
	float swing=t*(1.53+.38*s)+phase;
	float tilt=0.,roll=0.,yaw=0.;
	vec2 at=vec2(.5);
	vec3 local=vec3(UV*2.-1.,0.);
	float size=0.;
	light=1.;
	opacity=1.;
	if(sea==4){
		// Members follow one curving current, with a second, deeper shoal.
		float far_band=step(5.5,n);
		float member=n-6.*far_band;
		float side=1.-2.*far_band;
		float run=fract(.296+.044*t+.491*far_band);
		float x=1.27*run-.055-.031*member+.016*sin(swing*.41);
		float route=x*7.+.79+2.2*far_band;
		at.x=.5+side*(x-.5);
		at.y=.456+.056*far_band+.057*sin(route)+.086*(s-.5)+.017*cos(.91*t+n*2.4);
		d=15.4+1.7*s+4.7*far_band+.95*cos(route);
		size=(14.8+5.1*dye)*(1.-.35*far_band);
		opacity=windowed(x)*(.90-.30*far_band);
		float pulse=t*(7.6+.8*s)+phase;
		float aft=1.-smoothstep(-1.,.38,local.x);
		float sweep=sin(pulse+3.4*local.x);
		local.z+=.48*aft*sweep;
		local.x+=.18*aft*sweep*sweep;
		local.y+=.091*aft*sweep+.031*sin(pulse+local.x);
		local.x*=side;
		tilt=side*(.165*cos(route)+.046*sin(pulse*.32));
		yaw=.21*cos(route)+.18*cos(pulse);
		light=.67+.22*dye+.32*pow(max(0.,cos(t*2.14+n*1.8)),5.);
	}else if(sea==3){
		// Short, ballistic shavings from the gear teeth. Dust beside the
		// bob drifts away from its path after each pass.
		if(n<3.5){
			// One small cast-off each half-swing, then a quiet interval.
			u=fract(.526+.056*n+(1.692/3.141593)*t+.021*sin(n*13.))*1.64;
			at=branch.xy+vec2((.091*(s-.65)-.017)*u,.061*u-(.395+.228*dye)*u*(1.-u));
			d=branch.z-.075-.41*u;
			size=4.15+2.6*s;
			opacity=windowed(u)*.94;
		}else{
			u=fract(lane.y+t*.238);
			float beat=(t-u*4.20168)*1.692;
			vec2 wake=vec2(.226*sin(beat)+u*(.67*cos(beat)+.44*(dye-.32)),.23+1.18*u*u-.41*u*s);
			at=bob.xy+wake/(bob.z*pixel*table);
			d=bob.z-.47+.83*u;
			size=3.05+2.2*s;
			opacity=windowed(u)*.84;
		}
		tilt=t*(3.6+1.84*s)+phase;
		roll=sin(tilt*.86)*1.22;
		light=.7+.41*pow(abs(cos(roll)),4.);
	}else{
		// A petal rolls across the fall line. Small differences in depth,
		// curvature and free rotation keep the folds from facing us together.
		if(sea==0){
			float gust=.044*sin(swing)+.026*cos(.75*t+2.*phase);
			at.x=hall?.114+.144*dye+.352*u+gust:.599+.205*dye-.365*u+gust;
			at.y=.195+.083*s+.49*u+.044*cos(swing*.67);
			size=6.9+5.1*s;
			tilt=phase+.49*t+1.05*sin(swing*.59);
			roll=.88*sin(swing*1.4);
			yaw=.89*cos(swing);
			opacity=windowed(u)*.83;
		}else if(sea==1){
			u=fract(lane.y+t*(.092+.032*s));
			at.x=.057+.872*u+.02*sin(swing);
			at.y=.494+.18*(s-.5)-.17*u+.067*cos(swing*.54);
			size=14.2+5.4*dye;
			tilt=-.27+.28*cos(swing)+.21*sin(phase+u*6.);
			roll=phase+.92*t+.47*sin(swing);
			yaw=.18+.62*cos(t*1.21+phase);
			local.y+=.23*cos(local.x*2.55-.61*t+phase);
			local.z+=.29*abs(local.x+.091)+.086*local.y;
			opacity=.94*windowed(u);
		}else if(sea==2){
			at.x=.18+.66*s+.047*sin(swing)+.062*cos(phase+u*3.);
			at.y=.19+.64*u+.024*sin(swing*1.65);
			size=8.35+4.4*(1.-s);
			tilt=phase+.62*t+.77*sin(swing);
			roll=.44+1.32*cos(swing*.78);
			yaw=.51*sin(swing+.9);
			opacity=.89*windowed(u);
		}else if(sea==5){
			u=fract(lane.y+t*(.086+.039*dye));
			at=branch.xy+vec2(.09*(dye-.51)-(.366+.213*s)*u+.042*sin(swing)*u,.059*(s-.52)+.402*u+.055*sin(swing*.79)*u);
			d=mix(branch.z,14.+2.35*s,u);
			size=(12.7+6.63*dye)*(1.-.171*u);
			tilt=1.8*sin(swing*.67)+phase+.43*t;
			roll=.29+.96*sin(swing);
			yaw=.71*cos(swing*.68);
			opacity=.92*windowed(u);
		}
		local.z+=.20*local.y*local.y+.085*local.x*local.y;
		light=.64+.40*abs(cos(roll)*cos(yaw));
	}
	opacity*=smoothstep(.16,.22,at.y)*(1.-smoothstep(.944,.982,at.y));
	local.yz=turn(local.yz,roll);
	local.xz=turn(local.xz,yaw);
	local.xy=turn(local.xy,tilt);
	local*=size;
	local.xy+=(at-.5)*table;
	VERTEX=vec3(local.x,-local.y,local.z)*(pixel*d)-vec3(0.,0.,d);
}

// Positive inside the brush. A narrow feather leaves a tinted ink edge.
float lobe(vec2 p,float angle,float reach,float width){
	vec2 q=turn(p,-angle);
	float u=clamp(q.x/reach,0.,1.);
	float broad=4.*u*(1.-u)*width;
	broad*=.8+.13*fract(3.7*u);
	return min(min(q.x,reach-q.x),broad-abs(q.y));
}
vec4 maple(vec2 p){
	// Match the five forward-pointing lobes of the leaf on the live twig.
	p.x+=.31;
	vec2 mirrored=vec2(p.x,abs(p.y));
	float leaf=max(.112-length(p),lobe(p,0.,1.205,.226));
	leaf=max(leaf,lobe(mirrored,.61,1.036,.20));
	leaf=max(leaf,lobe(mirrored,1.22,.817,.178));
	float vein=.023-abs(p.y);
	leaf=max(leaf,min(vein,min(-p.x,.564+p.x)));
	vec3 dye_red=mix(vec3(.65,.105,.08),vec3(.94,.421,.116),dye);
	vec3 col=mix(vec3(.27,.063,.075),dye_red,smoothstep(-.02,.106,leaf));
	float line=max(vein,.016-abs(turn(mirrored,-.61).y));
	col=mix(col,vec3(1.,.72,.31),smoothstep(-.026,.013,line)*.73);
	return vec4(col,leaf);
}
vec4 petal(vec2 p){
	float u=clamp(.61+.57*p.x,0.,1.);
	float bow=.085*p.x*p.x;
	float r=sqrt(4.*u*(1.-u))*(.23+.43*u);
	float edge=min(.73-p.x-.122*exp(-70.*p.y*p.y),p.x+.861);
	float leaf=min(edge,r-abs(p.y-bow));
	vec3 col=mix(vec3(.63,.07,.125),vec3(1.,.5,.53),smoothstep(.08,1.07,u+p.y*.32));
	col=mix(col,vec3(1.,.78,.72),dye*.32+.66*smoothstep(.4,.74,p.x-.27*p.y));
	col=mix(col,vec3(.42,.064,.117),.58*(1.-smoothstep(-.01,.12,leaf)));
	col+=vec3(.11,.077,.075)*(1.-smoothstep(.015,.085,abs(p.y-bow)));
	return vec4(col,leaf);
}
vec4 blossom(vec2 p){
	// Cream standard, folded keel and a single warm spot at the throat.
	vec2 q=p+vec2(.55,0.);
	float petal_a=lobe(q,-.21,1.39,.476);
	float petal_b=lobe(q,.45,1.019,.265);
	float stem=min(.065-abs(p.y),min(p.x+.876,-q.x+.23));
	vec3 col=mix(vec3(.65,.5,.205),vec3(1.,.97,.82),smoothstep(-.61,.46,p.x-.81*p.y));
	col=mix(col,vec3(.96,.79,.48),smoothstep(.01,.07,petal_b));
	col=mix(col,vec3(.31,.31,.112),smoothstep(-.022,.02,stem));
	return vec4(col,max(stem,max(petal_a,petal_b)));
}
vec4 paper_strip(vec2 p){
	float folded=abs(p.x+.091);
	float edge=min(.909-abs(p.x),.394-abs(p.y)-.034*p.x);
	edge=min(edge,.982-.87*p.x+.74*p.y);
	vec3 col=mix(vec3(.77,.49,.29),vec3(1.,.932,.713),smoothstep(-.176,.13,p.x));
	col=mix(col,vec3(.42,.19,.114),.63*(1.-smoothstep(-.016,.108,edge)));
	col+=.12*vec3(1.,.75,.51)*(1.-smoothstep(.02,.082,folded));
	float seal=max(abs(p.x-.558),abs(p.y-.06))-.143;
	col=mix(col,vec3(.696,.15,.085),1.-smoothstep(-.043,.017,seal));
	float lines=min(abs(p.y+.106),abs(p.y-.051));
	float brush=smoothstep(-.8,-.68,p.x)*(1.-smoothstep(.02,.25,p.x));
	col=mix(col,vec3(.32,.16,.15),.61*brush*(1.-smoothstep(.029,.073,lines)));
	return vec4(col,edge);
}
vec4 brass(vec2 p){
	float foot=p.y+.113*p.x;
	float edge=min(.33-abs(foot),.69-abs(p.x)-.36*foot);
	vec3 patina=mix(vec3(.53,.217,.09),vec3(1.,.745,.29),smoothstep(-.16,.27,p.x-.73*p.y));
	return vec4(mix(patina,vec3(1.,.94,.58),.7*smoothstep(.14,.3,-p.y)),edge);
}
vec4 silver(vec2 p){
	// Rounded shoulder, narrowing peduncle and a forked, darker tail.
	float u=clamp((p.x+.593)/1.48,0.,1.);
	float girth=.065+.196*sin(3.141593*pow(u,1.35));
	float back=p.y+.035*sin(3.141593*u);
	float body=min(girth-abs(back),min(.863-p.x,p.x+.652));
	vec2 flap=vec2(-p.x-.49,abs(p.y));
	float tail=lobe(flap,.59,.537,.108);
	float fin=lobe(vec2(p.x+.19,-p.y-.13),2.42,.355,.097);
	float edge=max(body,max(tail,fin));
	vec3 col=mix(vec3(.09,.27,.40),vec3(.44,.77,.83),smoothstep(-.22,-.06,back));
	col=mix(col,vec3(.99,.935,.743),smoothstep(-.03,.15,back));
	float flash=1.-smoothstep(.01,.069,abs(back-.024));
	col=mix(col,vec3(.96,1.,1.),.92*flash);
	col=mix(col,vec3(.088,.255,.368),.7*(1.-smoothstep(-.04,.077,body)));
	col=mix(col,vec3(.60,.859,.92),.65*smoothstep(.01,.09,max(tail,fin)));
	col=mix(col,vec3(.018,.087,.194),1.-smoothstep(.028,.069,length(p-vec2(.648,-.047))));
	return vec4(col,edge);
}
void fragment(){
	vec2 p=UV*2.-1.;
	vec4 mark=vec4(0.,0.,0.,-1.);
	if(sea==0)mark=blossom(p);
	else if(sea==1)mark=paper_strip(p);
	else if(sea==2)mark=petal(p);
	else if(sea==3)mark=brass(p);
	else if(sea==4)mark=silver(p);
	else if(sea==5)mark=maple(p);
	float aa=clamp(.71*fwidth(mark.a),.018,.135);
	float paper=fract(52.982*fract(dot(floor(p*vec2(17.,26.)),vec2(.06711,.00584))));
	ALBEDO=mark.rgb*(.91+.15*paper)*light*mix(vec3(1.),rim,.14);
	ALPHA=smoothstep(-aa,aa,mark.a)*opacity;
}
