shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D mural : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crop = vec4(0.0,0.0,1.0,1.0);
uniform float focus = 1.0;
uniform vec2 sun_position = vec2(.46,.53);
uniform vec3 scattered : source_color = vec3(1.0,.80,.53);
uniform float flicker = 0.0;
uniform float sea = 0.0;

void fragment() {
	vec2 at = crop.xy + UV*crop.zw;
	// The skyline is well behind the characters. Preserve the brushstrokes
	// on buildings, soften distant ridges and high mist by another half stop.
	float mist=1.0-smoothstep(.16,.84,UV.y);
	float lens=focus + mist*.62;
	vec3 ink=textureLod(mural,at,lens).rgb;
	vec2 pixel=1./vec2(textureSize(mural,0));
	vec2 b=pixel*1.36*focus;
	ink=ink*.60 + .10*(
		textureLod(mural, at+vec2(b.x,b.y),lens).rgb+
		textureLod(mural, at+vec2(-b.x,b.y),lens).rgb+
		textureLod(mural, at-b,lens).rgb+
		textureLod(mural, at+vec2(b.x,-b.y),lens).rgb);
	vec2 d = UV-sun_position;
	float cone=exp(-13.*dot(d,d));
	float rays=pow(max(0.,sin((d.x*.95-d.y*.23)*57.0+flicker*.43+sea)*.5+.5),6.);
	float soft = .025 + .014*flicker + .043*rays;
	ink=mix(ink,scattered,soft*cone);
	// Edge falloff directs the eye toward the middle distance.
	float vig=1.-.19*dot(UV-.5,UV-.5)*2.;
	ALBEDO=ink*vig*.96;
}
