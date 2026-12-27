shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_mix, depth_draw_never;
// One folded, sealed envelope per instance. The curve is a helix around
// the central cord, not a screen-space particle overlay.
uniform float clock=0.;
uniform float eclipse=0.;
uniform float release=0.;
uniform float press=0.;
varying float shine;
varying float fade;
varying float kind;
void vertex(){
	float r=INSTANCE_CUSTOM.y;
	float a=(INSTANCE_CUSTOM.x+clock*(.018+.012*r))*6.2831853;
	float v=sin(a), u=cos(a);
	float near=.5+.5*v;
	float sway=sin(5.*a+INSTANCE_CUSTOM.x*50.+clock*1.96);
	float w=(.068+.106*INSTANCE_CUSTOM.z)*(.76+near*.43);
	float pitch=a*2.+clock*(.7+r*.36)+.3*sway;
	vec3 centre=vec3(u*(4.65+1.69*r),.17+u*.93+(r-.5)*.914+.47*v+.106*sway,1.77*v);
	centre.y+=release*.37*cos(2.*a+r*23.);
	centre.x*=1.+.018*press;
	vec3 travel=normalize(vec3(-v,-v*.226+u*.113+.098*sway,u*.52));
	vec3 fold=normalize(cross(travel,vec3(.12,.52*sin(pitch),1.)));
	vec3 delta=VERTEX.x*travel+.64*VERTEX.y*fold*cos(pitch)+.64*VERTEX.y*cross(travel,fold)*sin(pitch);
	VERTEX=centre+w*delta;
	shine=.46+.5*abs(cos(pitch));
	fade=(.41+.35*near)*smoothstep(.49,1.95,abs(centre.x))*(1.-.55*eclipse);
	kind=INSTANCE_CUSTOM.w;
}
void fragment(){
	vec2 p=UV-.5;
	float wing=.016-abs(abs(p.x)*1.07+p.y-.105);
	float seam=smoothstep(-.058,.02,wing);
	float seal=1.-smoothstep(.061,.138,length((p-vec2(0.,.052))*vec2(1.,.62)));
	vec3 paper=mix(vec3(.99,.674,.253),vec3(1.,.92,.70),kind);
	vec3 pigment=mix(paper,vec3(.42,.075,.027),seam*.71+.24*smoothstep(.423,.50,max(abs(p.x),abs(p.y))));
	ALBEDO=mix(pigment,vec3(.74,.09,.03),seal)*shine;
	ALPHA=fade;
}
