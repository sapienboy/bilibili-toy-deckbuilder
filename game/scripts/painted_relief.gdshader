shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, blend_mix;

uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 rim_rgb : source_color;
uniform vec3 fill_rgb : source_color;
uniform vec3 light_rgb : source_color;
uniform vec3 lamp_rgb : source_color;
uniform vec3 sun_ray;
uniform vec3 lamp_ray;
uniform vec3 strike;
uniform vec2 pivot;
uniform vec2 stock_step;
uniform float power;
uniform float flash;
uniform float foil;
varying vec2 local_position;
varying float azimuth;

void vertex() {
	local_position=UV2;
	azimuth=COLOR.a*6.283185-3.141593;
}

float elevation(vec4 sample_at) {
	// A traced alpha edge reads as a bevel, the inked creases as valleys.
	return sample_at.a*(.58+.42*dot(sample_at.rgb,vec3(.28,.59,.13)));
}

void fragment() {
	vec4 base=texture(plate,UV);
	if (base.a<.012) discard;
	vec2 step_uv=stock_step;
	vec2 dx=vec2(step_uv.x,0.);
	vec2 dy=vec2(0.,step_uv.y);
	vec2 slope=vec2(elevation(texture(plate,UV-dx))-elevation(texture(plate,UV+dx)),
	                elevation(texture(plate,UV-dy))-elevation(texture(plate,UV+dy)));
	float c=cos(azimuth);
	float sn=sin(azimuth);
	slope=mat2(vec2(c,sn),vec2(-sn,c))*slope;
	vec2 radial=(local_position-pivot)*vec2(1.58,1.30);
	vec3 n=normalize(vec3(radial*.82+slope*1.65,1.));
	vec3 view=vec3(0.,0.,1.);
	vec3 key=normalize(sun_ray);
	vec3 lamp=normalize(lamp_ray+vec3(-radial*.38,0.));
	float key_light=smoothstep(-.43,.87,dot(n,key));
	float edge=pow(max(0.,1.-n.z),1.38);
	float grazing=max(0.,dot(n,key));
	float lum=dot(base.rgb,vec3(.28,.57,.15));
	float metal=smoothstep(.36,.89,lum);
	float cold=smoothstep(.01,.38,base.b-base.r);
	float brass=smoothstep(.07,.39,base.r-base.b)*smoothstep(.02,.18,base.g-base.b);
	float spec=pow(max(0.,dot(n,normalize(view+key))),23.)*(.32+.68*metal);
	float bounce=smoothstep(.58,.98,local_position.y);
	vec3 shade=mix(vec3(.83,.81,.87),fill_rgb,.105);
	vec3 diff=mix(shade,vec3(1.015)+rim_rgb*.088,key_light*power);
	vec3 rgb=base.rgb*mix(vec3(1.),COLOR.rgb,.48)*diff;
	rgb+=rim_rgb*(edge*(.10+.32*grazing)+spec*(.07+.16*brass+.10*cold));
	rgb+=lamp_rgb*(.05+.11*brass)*pow(max(0.,dot(n,lamp)),3.1)*metal;
	rgb+=fill_rgb*(.032*lum+.028*bounce);
	vec3 reach=vec3(strike.xy-local_position,.39);
	float d2=dot(reach,reach);
	float near=clamp(strike.z/(.5+2.1*d2),0.,1.2);
	vec3 beam=normalize(reach);
	float glint=pow(max(0.,dot(n,normalize(view+beam))),28.);
	float side=smoothstep(-.17,.84,dot(n,beam));
	rgb+=light_rgb*(near*side*(.104+.076*metal)+glint*near*.24+flash*.13);
	rgb+=vec3(1.,.81,.48)*foil*(edge*.39+.055);
	ALBEDO=clamp(rgb,vec3(0.),vec3(1.));
	ALPHA=base.a;
}
