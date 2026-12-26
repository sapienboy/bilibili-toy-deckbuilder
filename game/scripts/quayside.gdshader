shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float pulse=1.;
uniform vec3 tint : source_color=vec3(1.,.86,.71);
varying vec3 point;
void vertex(){point=VERTEX;}
void fragment(){
	vec3 painted=COLOR.rgb;
	float l=COLOR.a;
	float noise=fract(sin(dot(floor(point.xy*97.),vec2(42.37,58.67)))*2841.29);
	float edge=max(0.,dot(NORMAL,normalize(vec3(-sign(point.x),1.75,.62))));
	float weather=.91+.16*noise;
	painted*=weather*vec3(.68+.32*edge);
	painted+=tint*(.13*edge*edge);
	ALBEDO=painted*(1.+l*.72*pulse)+l*tint*.14*pulse;
}
