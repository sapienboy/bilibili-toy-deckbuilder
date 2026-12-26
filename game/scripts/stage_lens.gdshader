shader_type canvas_item;
render_mode unshaded;
// Read only the miniature's independent 3D buffer. The main canvas, actor
// illustrations, hand and interface never enter this viewport.
uniform sampler2D miniature : hint_screen_texture, repeat_disable, filter_linear;
void fragment(){
	vec2 uv=SCREEN_UV;
	float edge=abs(uv.x-.5)*2.;
	float near_lens=smoothstep(.67,.99,edge)*smoothstep(.74,.98,uv.y);
	float roof=1.-smoothstep(.0,.35,uv.y);
	float lens=near_lens+.37*roof+.12*smoothstep(.80,1.,edge);
	vec3 c=textureLod(miniature,uv,0.).rgb;
	if(lens>.024){
		vec2 radius=vec2(.0029,.0076)*lens;
		vec3 b=c*.125;
		for(int i=0;i<7;i++){
			float phi=float(i)*2.3999632;
			vec2 q=vec2(cos(phi),sin(phi))*(.52+.079*float(i));
			b+=textureLod(miniature,clamp(uv+q*radius,vec2(.001),vec2(.999)),0.).rgb*.125;
		}
		c=mix(c,b,smoothstep(.0,.68,lens));
		c+=b*max(0.,dot(b,vec3(.25,.64,.11))-.45)*.28*lens;
	}
	COLOR=vec4(c*(1.-near_lens*.25),1.);
}
