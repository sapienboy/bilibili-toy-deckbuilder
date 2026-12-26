shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D mural : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crop = vec4(0.0,0.0,1.0,1.0);
uniform float focus = 1.0;
uniform vec2 sun_position = vec2(.46,.53);
uniform vec3 scattered : source_color = vec3(1.0,.80,.53);
uniform vec3 cool : source_color = vec3(.04,.12,.21);
uniform float flicker = 0.;
uniform float sea = 0.;
uniform float exposure=1.;
uniform vec2 water=vec2(.0,.0);
uniform float clock=0.;
uniform float fury=0.;

// Light through the roof and gaps in the rigging. The angular spread and
// extinction are independent of the camera and the painting never deforms.
float shaft(vec2 delta) {
	float d=delta.x+.28*delta.y;
	float a=d/(.84+delta.y*.49);
	float w=sin(15.*a+clock*.17+sea)*.27+sin(a*38.-clock*.25)*.17;
	float cone=exp(-2.4*d*d)*(1.-smoothstep(.10,.69,delta.y));
	return cone*(.24+smoothstep(.02,.40,w)*.70+smoothstep(.75,.99,sin(a*111.+clock*.23))*.22);
}
void fragment(){
	vec2 at=crop.xy+UV*crop.zw;
	vec2 delta=(at-sun_position)*vec2(2.70,1.);
	// The painted shoreline is behind the raised playing surface. Keep the
	// middle band readable while upper clouds roll out of the focal plane.
	float edges=pow(abs(UV.x-.5)*2.,3.);
	float high=1.-smoothstep(.12,.67,UV.y);
	float lens=focus+high*.95+edges*.41;
	vec3 body=textureLod(mural,at,lens).rgb;
	vec3 fog=textureLod(mural,at,lens+1.8).rgb;
	float luma=dot(body,vec3(.26,.63,.11));
	float hot=smoothstep(.48,.90,dot(fog,vec3(.28,.57,.15)));
	float cone=exp(-4.9*dot(delta,delta));
	float shaftLight=shaft(delta);
	float mist=smoothstep(.61,.88,UV.y);
	vec3 ink=mix(body,fog,.075+.14*high);
	ink=(ink-vec3(.43))*1.11+vec3(.409);
	ink=mix(ink,cool,.055+.21*(1.-luma)*(1.-cone));
	ink*=1.-.33*edges-.17*high;
	ink+=fog*hot*(.138+.036*flicker);
	// Light is scattered in the painted band of water, never in the
	// bridge or on the performers. Keep the architectural lines fixed.
	float pool=smoothstep(water.x,water.x+.021,at.y)*(1.-smoothstep(water.y-.017,water.y,at.y));
	float line=sin(at.y*986.+sin(234.*at.y+clock*.85)*1.42+cos(at.x*72.+at.y*182.+clock));
	float swell=sin(at.x*137.+at.y*231.+clock*.61);
	float glint=smoothstep(.76,.995,line)*(.51+.42*swell);
	ink+=scattered*glint*(hot*.22+.028)*pool;
	vec3 lamp=mix(scattered,vec3(1.,.95,.80),.22);
	ink+=lamp*(.075*shaftLight+.144*cone+.055*mist)*(exposure+.035*flicker);
	ink=mix(ink,ink*cool*1.16+scattered*.17,.28*fury);
	ALBEDO=max(vec3(0.),ink);
}
