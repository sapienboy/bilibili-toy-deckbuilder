shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// RGB = ground pigment, alpha = material mark baked with the Blender mesh.
uniform float clock=0.;
uniform vec3 light : source_color=vec3(1.,.83,.5);
uniform vec3 fill : source_color=vec3(.7,.89,.96);
uniform float shine=1.;
uniform float impact=0.;
varying vec3 point;
varying vec3 world;
void vertex(){
	point=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	if (!FRONT_FACING)n=-n;
	float tag=COLOR.a;
	float metal=smoothstep(.12,.17,tag)*(1.-smoothstep(.27,.34,tag));
	float glass=smoothstep(.57,.79,tag);
	float wick=smoothstep(.95,.999,tag);
	float rope=smoothstep(.42,.49,tag)*(1.-smoothstep(.54,.62,tag));
	vec2 at=vec2(point.x+point.z*.27,point.y+.62*point.z);
	vec2 q=floor(at*vec2(186.,349.));
	float dry=fract(52.982*fract(dot(q,vec2(.06711,.00584))));
	float fleck=smoothstep(.81,.98,dry);
	float scroll=cos(86.*at.y+sin(at.x*43.+sin(at.y*23.)*.33)*1.73+dry*1.3);
	vec3 key=normalize(vec3(-sign(world.x)*.43,.62,.52));
	float hot=max(.0,dot(n,key));
	float rim=pow(1.-clamp(abs(n.z),0.,1.),2.3);
	float spec=pow(max(0.,dot(n,normalize(key+VIEW))),18.);
	float lift=.82+.248*hot;
	vec3 lit=COLOR.rgb*(.86+.14*dry+.054*scroll)*lift;
	lit+=metal*light*(.24*spec+.11*hot*hot+.08*fleck+.095*rim);
	lit+=fill*(.095*rim+.022+.045*rope);
	float pulse=.95+.047*sin(clock*3.16+world.x)+.025*cos(clock*6.27+world.y);
	float pulp=.87+.09*dry+.04*scroll;
	vec3 fire=COLOR.rgb*(1.01+.18*hot+.18*pulse)*pulp+(.046+.151*wick)*light;
	fire=mix(fire,fire*vec3(1.,.937,.8),1.-wick);
	vec3 glaze=mix(lit,fire,glass);
	glaze*=.86+.14*shine+impact*.18;
	glaze+=mix(fill,light,hot)*(.022+.053*impact);
	glaze+=wick*vec3(.21,.115,.026);
	ALBEDO=clamp(glaze,vec3(0.),vec3(1.));
}
