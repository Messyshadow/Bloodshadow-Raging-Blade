shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D spray : repeat_enable,filter_linear_mipmap;
void fragment(){
	float x=UV.x+0.096*UV.y*sin(7.*UV.y+TIME*.72);
	float p=texture(spray,vec2(x*1.4,UV.y*.75-TIME*.43)).r;
	float s=texture(spray,vec2(x*4.3,UV.y*2.4-TIME*1.48)).r;
	float end=1.-smoothstep(.57,1.,UV.y);
	float edge=1.-smoothstep(.21,.56,abs(x-.5)+.41*(p-.5));
	edge*=smoothstep(.0,.06+abs(p-.52)*.16,UV.y);
	ALBEDO=vec3(.54,.65,.8)*(.13+.54*s+.25*p);
	ALPHA=clamp((p*.88+s*.33)*edge*end,.0,.79);
}
